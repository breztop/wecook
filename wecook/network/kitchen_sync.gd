extends RefCounted

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Hold := Kitchen.Hold
const SnapshotPacket := preload("res://network/snapshot_packet.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Fields := preload("res://network/kitchen_fields.gd")
const SLOT_FIELDS := Fields.SLOT_FIELDS
const PLAYER_FIELDS := Fields.HAND_FIELDS+2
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
			Hold.press(holds, actor, id, true)
		Kitchen.UseResult.APPLIED:
			Hold.press(holds, actor, id, kitchen.state.resolve_hand(actor,id) == State.HandAction.HOLD)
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
		values.append_array(Fields.slot_fields(slot,revisions[id]))
	for actor in [1, 2]:
		values.append_array(Fields.hand_fields(s,actor))
		values.append(stations.find(kitchen.focused.get(actor, &"")))
		values.append(ceili(kitchen.recovery[actor] * 1000))
	for ticket in s.orders:
		values.append(s.rules.recipes.find(ticket.recipe))
		values.append(roundi(ticket.expires_at * 1000))
	var loose := kitchen.flight.food.encode_loose(stations)
	# Full kitchens have more counters than the old ten-slot template.
	# Compress the snapshot as one datagram, including the loose-food list.
	return SnapshotPacket.encode([values, s.notice_for(1), s.notice_for(2), loose, kitchen.cues])


func _decode_loose(data: PackedInt32Array) -> Pass:
	return Pass.decode_loose(data, stations, [1,2], kitchen.bounds,
		func(id): return kitchen.stations[id].item_view.global_position.y,
		(func(at): return kitchen.motion.height(at)) if kitchen.motion else Callable())


func apply(data: PackedByteArray, epoch: int, previous: int) -> int:
	var packet := SnapshotPacket.decode(data, 1200, 4096, 5)
	if packet.is_empty() or not packet[0] is PackedInt32Array \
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
		if not Fields.valid_slot(v,i,s.rules.plate_stock):
			return previous
		var id: StringName = stations[(i - cursor) / SLOT_FIELDS]
		if s.slots[id].kind == State.Kind.BAO_CRIMP:
			if v[i + 1] not in [0, 1000, 2000, 3000] or (v[i + 1] != 0 and v[i] not in State.BAO_RAW):
				return previous
	for i in range(players, base, PLAYER_FIELDS):
		if not Fields.valid_hand(v,i,s.rules.plate_stock) or v[i+3] >= stations.size() or v[i+3] < -1:
			return previous
		if v[i+4] < 0 or v[i+4] > ceili(s.rules.respawn_seconds * 1000):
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
		Fields.apply_slot(slot,v,cursor)
		revisions[id] = v[cursor+3]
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
		Fields.apply_hand(s,actor,v,cursor)
		var index := v[cursor+3]
		kitchen.focused[actor] = stations[index] if index >= 0 else &""
		s.notices[actor] = packet[actor]
		s._notice_deadlines[actor] = s.elapsed + 1
		kitchen.set_recovery(actor, v[cursor+4] / 1000.0)
		cursor += PLAYER_FIELDS
	s.orders.clear()
	for i in range(cursor, v.size(), 2):
		s.orders.append(State.Ticket.new(s.rules.recipes[v[i]], v[i + 1] / 1000.0))
	kitchen.preview_guest_target()
	kitchen.refresh_world()
	return v[1]
