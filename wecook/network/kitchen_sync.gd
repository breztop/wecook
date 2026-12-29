extends RefCounted

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Pass := preload("res://kitchen/rules/food_pass.gd")
const PARCEL_FIELDS := 9
const SLOT_FIELDS := 5
const PLAYER_FIELDS := 4
const COUNTERS := [
	"score", "served", "last_dish", "missed", "unserved", "streak", "best_streak", "dirty_plates",
	"plates_washed", "food_burned", "food_discarded", "late_deductions",
]

# IDs index the same level's sorted stations and recipe resources on both peers.
var stations: Array[StringName] = []
var revisions: Dictionary[StringName, int] = {}
var holds: Dictionary[int, StringName] = {}
var kitchen: Kitchen


func _init(world: Kitchen) -> void:
	kitchen = world
	stations.assign(world.stations.keys())
	stations.sort_custom(func(a, b): return String(a) < String(b))
	world.flight.landed.connect(_landed)
	reset()


func _landed(id: StringName) -> void:
	if id != &"":
		revisions[id] += 1


func reset() -> void:
	holds.clear()
	for id in stations:
		revisions[id] = 0


# A missing predicted target is still a press. Include the known revisions
# so the host can select a reachable target without accepting stale work.
func use_payload(epoch: int, sequence: int, pressed: bool, station: StringName) -> PackedByteArray:
	var values := PackedInt32Array([epoch, sequence, int(pressed), stations.find(station)])
	if pressed:
		for id in stations:
			values.append(revisions[id])
	return values.to_byte_array()


func apply_use(actor: int, data: PackedByteArray) -> StringName:
	if data.size() < 16:
		return &"invalid"
	var pressed := data.decode_s32(8)
	var index := data.decode_s32(12)
	if pressed == 0 and data.size() == 16 and index == -1:
		return use(actor, -1, 0)
	if pressed != 1 or data.size() != 16 + 4 * stations.size() or index < -1 or index >= stations.size():
		return &"invalid"
	if index == -1:
		index = stations.find(kitchen.target_for(kitchen.cooks[actor]))
		if index == -1:
			holds.erase(actor)
			return &"out_of_range"
	return use(actor, index, data.decode_s32(16 + 4 * index))


func use(actor: int, index: int, revision: int) -> StringName:
	holds.erase(actor)
	if index == -1:
		return &""
	if index < 0 or index >= stations.size():
		return &"unknown_station"
	var id := stations[index]
	if revisions[id] != revision:
		return &"station_changed"
	var result := kitchen.try_interact_result(actor, id)
	match result:
		Kitchen.UseResult.OUT_OF_RANGE:
			return &"out_of_range"
		Kitchen.UseResult.REJECTED:
			return &"unavailable"
		Kitchen.UseResult.HOLD:
			# Multiple empty-hand cooks may work on one board/sink. A hold
			# has not mutated the inventory, so it does not invalidate a peer.
			holds[actor] = id
		Kitchen.UseResult.APPLIED:
			holds[actor] = id
			revisions[id] += 1
		Kitchen.UseResult.UNCHANGED:
			pass
	return &""


func snapshot(epoch: int, sequence: int) -> PackedByteArray:
	var s := kitchen.state
	var values := PackedInt32Array([epoch, sequence, int(kitchen.shift_paused), s.phase, roundi(s.elapsed * 1000), kitchen.workers])
	for field in COUNTERS:
		values.append(s.get(field))
	for recipe in s.rules.recipes:
		values.append(s.served_by_recipe.get(recipe, 0))
	for id in stations:
		var slot := s.slots[id]
		values.append_array(PackedInt32Array([slot.item, roundi(slot.timer * 1000), int(slot.working), revisions[id], slot.stack]))
	for actor in [1, 2]:
		values.append(s.held_item(actor))
		values.append(stations.find(kitchen.focused.get(actor, &"")))
		values.append(s.dirty_hands.get(actor, 0))
		values.append(ceili(kitchen.recovery[actor] * 1000))
	for ticket in s.orders:
		values.append(s.rules.recipes.find(ticket.recipe))
		values.append(roundi(ticket.expires_at * 1000))
	var loose := PackedInt32Array()
	for id in kitchen.flight.food.parcels:
		var p := kitchen.flight.food.parcels[id]
		loose.append_array(PackedInt32Array([id, p.item, p.owner, roundi(p.age * 1000),
				roundi(p.origin.x * 1000), roundi(p.origin.z * 1000), roundi(p.target.x * 1000),
				roundi(p.target.z * 1000), stations.find(p.station)]))
	# Full kitchens have more counters than the old ten-slot template.
	# Compress the snapshot as one datagram, including the loose-food list.
	return var_to_bytes([values, s.notice_for(1), s.notice_for(2), loose, kitchen.cues]).compress(FileAccess.COMPRESSION_DEFLATE)


func _decode_loose(data: PackedInt32Array) -> Pass:
	if data.size() % PARCEL_FIELDS or data.size() > PARCEL_FIELDS * (Pass.LIMIT + Pass.COOKWARE_LIMIT):
		return null
	var food := Pass.new()
	var cookware := 0
	for i in range(0, data.size(), PARCEL_FIELDS):
		var id := data[i]
		var p := Pass.Parcel.new()
		p.item = data[i + 1]
		p.owner = data[i + 2]
		p.age = data[i + 3] / 1000.0
		p.origin = Vector3(data[i + 4], Pass.RELEASE_HEIGHT * 1000, data[i + 5]) / 1000.0
		if kitchen.motion:
			p.origin.y += kitchen.motion.height(p.origin)
		p.target = Vector3(data[i + 6], 0, data[i + 7]) / 1000.0
		var index := data[i + 8]
		if id <= 0 or food.parcels.has(id) or p.owner not in [1, 2] or p.age < 0 or p.age > Pass.TIME:
			return null
		if p.cookware():
			cookware += 1
			if cookware > Pass.COOKWARE_LIMIT or p.age != Pass.TIME or index != -1:
				return null
		elif p.item not in State.RAW and p.item not in State.CHOPPED:
			return null
		if index < -1 or index >= stations.size():
			return null
		for point in [p.origin, p.target]:
			if absf(point.x) > kitchen.bounds.x+0.32 or absf(point.z) > kitchen.bounds.y+0.32:
				return null
		if index >= 0:
			p.station = stations[index]
			p.target.y = kitchen.stations[p.station].item_view.global_position.y
		food.parcels[id] = p
		food.serial = maxi(food.serial, id)
	return food if food.parcels.size() - cookware <= Pass.LIMIT else null


func apply(data: PackedByteArray, epoch: int, previous: int) -> int:
	if data.size() > 1200:
		return previous
	var decoded := data.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE)
	if decoded.is_empty():
		return previous
	var packet = bytes_to_var(decoded)
	if not packet is Array or packet.size() != 5 or not packet[0] is PackedInt32Array \
			or not packet[1] is String or not packet[2] is String:
		return previous
	if not packet[3] is PackedInt32Array or not packet[4] is PackedInt32Array or packet[4].size() != kitchen.cues.size():
		return previous
	var v: PackedInt32Array = packet[0]
	var s := kitchen.state
	var players := 6 + COUNTERS.size() + s.rules.recipes.size() + SLOT_FIELDS * stations.size()
	var base := players + 2 * PLAYER_FIELDS
	if v.size() < base or (v.size() - base) % 2 or v.size() > base + 2 * s.rules.DISPLAY_ORDER_LIMIT:
		return previous
	if v[0] != epoch or v[1] <= previous or v[3] not in [State.Phase.RUNNING, State.Phase.FINISHED]:
		return previous
	for i in range(base, v.size(), 2):
		if v[i] < 0 or v[i] >= s.rules.recipes.size():
			return previous
	var cursor := 6 + COUNTERS.size() + s.rules.recipes.size()
	for i in range(cursor, players, SLOT_FIELDS):
		if v[i] < 0 or v[i] >= State.ITEM_NAMES.size():
			return previous
		if v[i + 4] < 0 or v[i + 4] > s.rules.plate_stock:
			return previous
		var id: StringName = stations[(i - cursor) / SLOT_FIELDS]
		if s.slots[id].kind == State.Kind.BAO_CRIMP:
			if v[i + 1] not in [0, 1000, 2000, 3000] or (v[i + 1] != 0 and v[i] not in State.BAO_RAW):
				return previous
	for i in range(players, base, PLAYER_FIELDS):
		if v[i] < 0 or v[i] >= State.ITEM_NAMES.size() or v[i + 1] >= stations.size() or v[i + 1] < -1:
			return previous
		if v[i+3] < 0 or v[i+3] > ceili(s.rules.respawn_seconds * 1000):
			return previous
		var count := v[i + 2]
		if count < 0 or count > s.rules.plate_stock or (count > 0) != (v[i] == State.Item.DIRTY_PLATES):
			return previous
	var food := _decode_loose(packet[3])
	if food == null:
		return previous
	kitchen.flight.food = food
	kitchen.cues = packet[4]
	kitchen.shift_paused = bool(v[2])
	s.phase = v[3] as State.Phase
	s.elapsed = v[4] / 1000.0
	kitchen.workers = v[5] & 3
	cursor = 6
	for field in COUNTERS:
		s.set(field, v[cursor])
		cursor += 1
	for recipe in s.rules.recipes:
		s.served_by_recipe[recipe] = v[cursor]
		cursor += 1
	for id in stations:
		var slot := s.slots[id]
		slot.item = v[cursor] as State.Item
		slot.timer = v[cursor + 1] / 1000.0
		slot.working = bool(v[cursor + 2])
		revisions[id] = v[cursor + 3]
		slot.stack = v[cursor + 4]
		cursor += SLOT_FIELDS
	if kitchen.motion:
		var clock := kitchen.motion.clock
		var drift := s.elapsed - clock
		var next := s.elapsed if kitchen.shift_paused or absf(drift) > 0.15 else clock + drift * 0.18
		for parcel in food.parcels.values():
			if parcel.age >= Pass.TIME:
				var deck := kitchen.motion.support(parcel.target)
				if deck:
					parcel.target += deck.offset(next) - deck.offset(s.elapsed)
		kitchen.motion.seek(next)
	s.dirty_hands.clear()
	for actor in [1, 2]:
		s.hands[actor] = v[cursor] as State.Item
		var index := v[cursor + 1]
		kitchen.focused[actor] = stations[index] if index >= 0 else &""
		s.notices[actor] = packet[actor]
		s._notice_deadlines[actor] = s.elapsed + 1
		if v[cursor + 2] > 0:
			s.dirty_hands[actor] = v[cursor + 2]
		kitchen.set_recovery(actor, v[cursor+3] / 1000.0)
		cursor += PLAYER_FIELDS
	s.orders.clear()
	for i in range(cursor, v.size(), 2):
		s.orders.append(State.Ticket.new(s.rules.recipes[v[i]], v[i + 1] / 1000.0))
	kitchen.preview_guest_target()
	kitchen.refresh_world()
	return v[1]
