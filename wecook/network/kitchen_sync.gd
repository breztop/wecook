extends RefCounted

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const COUNTERS := [
	"score", "served", "missed", "unserved", "streak", "best_streak", "clean_plates", "dirty_plates",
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
	stations.sort()
	reset()


func reset() -> void:
	holds.clear()
	for id in stations:
		revisions[id] = 0


func use(actor: int, index: int, revision: int) -> StringName:
	holds.erase(actor)
	if index == -1:
		return &""
	if index < 0 or index >= stations.size():
		return &"unknown_station"
	var id := stations[index]
	if revisions[id] != revision:
		return &"station_changed"
	if not kitchen.try_interact(actor, id):
		return &"out_of_range"
	holds[actor] = id
	revisions[id] += 1
	return &""


func snapshot(epoch: int, sequence: int) -> PackedByteArray:
	var s := kitchen.state
	var values := PackedInt32Array([epoch, sequence, int(kitchen.shift_paused), s.phase, roundi(s.elapsed * 1000)])
	for field in COUNTERS:
		values.append(s.get(field))
	for recipe in s.rules.recipes:
		values.append(s.served_by_recipe.get(recipe, 0))
	for id in stations:
		var slot := s.slots[id]
		values.append_array(PackedInt32Array([slot.item, roundi(slot.timer * 1000), int(slot.working), revisions[id]]))
	for actor in [1, 2]:
		values.append(s.held_item(actor))
		values.append(stations.find(kitchen.focused.get(actor, &"")))
	for ticket in s.orders:
		values.append(s.rules.recipes.find(ticket.recipe))
		values.append(roundi(ticket.expires_at * 1000))
	return var_to_bytes([values, s.notice_for(1), s.notice_for(2)])


func apply(data: PackedByteArray, epoch: int, previous: int) -> int:
	if data.size() > 1200:
		return previous
	var packet = bytes_to_var(data)
	if not packet is Array or packet.size() != 3 or not packet[0] is PackedInt32Array \
			or not packet[1] is String or not packet[2] is String:
		return previous
	var v: PackedInt32Array = packet[0]
	var s := kitchen.state
	var base := 5 + COUNTERS.size() + s.rules.recipes.size() + 4 * stations.size() + 4
	if v.size() < base or (v.size() - base) % 2 or v.size() > base + 2 * s.rules.DISPLAY_ORDER_LIMIT:
		return previous
	if v[0] != epoch or v[1] <= previous or v[3] not in [State.Phase.RUNNING, State.Phase.FINISHED]:
		return previous
	for i in range(base, v.size(), 2):
		if v[i] < 0 or v[i] >= s.rules.recipes.size():
			return previous
	var cursor := 5 + COUNTERS.size() + s.rules.recipes.size()
	for i in range(cursor, base - 4, 4):
		if v[i] < 0 or v[i] >= State.ITEM_NAMES.size():
			return previous
	for i in [base - 4, base - 2]:
		if v[i] < 0 or v[i] >= State.ITEM_NAMES.size() or v[i + 1] >= stations.size() or v[i + 1] < -1:
			return previous
	kitchen.shift_paused = bool(v[2])
	s.phase = v[3] as State.Phase
	s.elapsed = v[4] / 1000.0
	cursor = 5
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
		cursor += 4
	for actor in [1, 2]:
		s.hands[actor] = v[cursor] as State.Item
		var index := v[cursor + 1]
		kitchen.focused[actor] = stations[index] if index >= 0 else &""
		s.notices[actor] = packet[actor]
		s._notice_deadlines[actor] = s.elapsed + 1
		cursor += 2
	s.orders.clear()
	for i in range(cursor, v.size(), 2):
		s.orders.append(State.Ticket.new(s.rules.recipes[v[i]], v[i + 1] / 1000.0))
	kitchen.refresh_world()
	return v[1]
