extends RefCounted

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Frame := preload("res://kitchen/kitchen_frame.gd")
const State := Kitchen.State


static func station_ids(kitchen: Kitchen) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(kitchen.stations.keys())
	# StringName's sort order can depend on when names were interned in each process.
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	return ids


static func signature(kitchen: Kitchen, ids: Array[StringName]) -> int:
	var rules := kitchen.level_rules
	var fields := [
		rules.duration, rules.ticket_lifetime, rules.chop_time, rules.cook_time, rules.burn_grace,
		rules.wash_time, rules.plate_stock, rules.plate_slots, rules.star_scores,
		rules.minimum_deliveries, rules.expiry_penalty, rules.start_on_first_serve,
		rules.plate_return_time, rules.order_schedule, kitchen.transform,
		(kitchen.get_node("World") as Node3D).transform, kitchen.camera.transform,
	]
	for ingredient in rules.ingredients:
		fields.append([ingredient.id, ingredient.title, ingredient.plate_form, ingredient.can_chop,
			ingredient.can_cook, ingredient.cook_form])
	for recipe in rules.recipes:
		fields.append([recipe.title, recipe.components, recipe.points])
	for id in ids:
		var station: Kitchen.Station = kitchen.stations[id]
		fields.append([id, station.kind, station.crate_ingredient, station.reach_size, station.transform])
	var seats := kitchen.spawns.keys()
	seats.sort()
	for seat in seats:
		fields.append([seat, kitchen.spawns[seat].transform])
	return hash(var_to_bytes(fields))


static func capture(kitchen: Kitchen, ids: Array[StringName]) -> Frame:
	var state := kitchen.state
	var frame := Frame.new()
	frame.elapsed = state.elapsed
	frame.shift_time = state.shift_time
	frame.phase = state.phase
	for counter in Frame.COUNTER_FIELDS:
		frame.counters.append(state.get(counter))
	for recipe in state.rules.recipes:
		frame.served_counts.append(state.served_by_recipe.get(recipe, 0))
	frame.positions.resize(Frame.SEAT_COUNT)
	frame.angles.resize(Frame.SEAT_COUNT)
	frame.hands.resize(Frame.SEAT_COUNT)
	frame.hands.fill(-1)
	frame.notices.resize(Frame.SEAT_COUNT)
	frame.focus.resize(Frame.SEAT_COUNT)
	frame.focus.fill(-1)
	for seat in kitchen.actor_ids:
		var index := seat - 1
		var cook := kitchen.cooks[seat]
		frame.positions[index] = cook.global_position
		frame.angles[index] = cook.avatar.rotation.y
		frame.hands[index] = state.held_item(seat)
		frame.notices[index] = state.notice_for(seat)
		frame.focus[index] = ids.find(kitchen.focused.get(seat, &""))
	for id in ids:
		var slot := state.slots[id]
		frame.station_items.append(slot.item)
		frame.station_working.append(int(slot.working))
		frame.station_progress.append(slot.timer)
	for order in state.orders:
		frame.order_recipes.append(state.rules.recipes.find(order.recipe))
		frame.order_deadlines.append(order.expires_at)
	return frame


static func can_apply(kitchen: Kitchen, frame: Frame, ids: Array[StringName], expected_phase: int) -> bool:
	var state := kitchen.state
	if (
		frame == null or frame.phase != expected_phase or not is_finite(frame.elapsed) or frame.elapsed < 0.0
		or not is_finite(frame.shift_time) or frame.shift_time < 0.0
		or frame.counters.size() != Frame.COUNTER_FIELDS.size()
		or frame.served_counts.size() != state.rules.recipes.size()
		or frame.positions.size() != Frame.SEAT_COUNT or frame.angles.size() != Frame.SEAT_COUNT
		or frame.hands.size() != Frame.SEAT_COUNT or frame.notices.size() != Frame.SEAT_COUNT
		or frame.focus.size() != Frame.SEAT_COUNT or frame.station_progress.size() != ids.size()
		or frame.station_items.size() != ids.size() or frame.station_working.size() != ids.size()
		or frame.order_recipes.size() != frame.order_deadlines.size()
	):
		return false
	for recipe in frame.order_recipes:
		if recipe < 0 or recipe >= state.rules.recipes.size():
			return false
	for index in frame.hands.size():
		var item := frame.hands[index]
		if item < -1 or item >= State.MAX_ITEM or (item >= 0 and not kitchen.cooks.has(index + 1)):
			return false
		if not frame.positions[index].is_finite() or not is_finite(frame.angles[index]):
			return false
	for item in frame.station_items:
		if item < 0 or item >= State.MAX_ITEM:
			return false
	return true


static func apply(kitchen: Kitchen, frame: Frame, ids: Array[StringName], snap: bool) -> void:
	var state := kitchen.state
	var focused := kitchen.focused
	state.elapsed = frame.elapsed
	state.shift_time = frame.shift_time
	state.phase = frame.phase as State.Phase
	for index in Frame.COUNTER_FIELDS.size():
		state.set(Frame.COUNTER_FIELDS[index], frame.counters[index])
	state.served_by_recipe.clear()
	for index in frame.served_counts.size():
		state.served_by_recipe[state.rules.recipes[index]] = frame.served_counts[index]
	state.hands.clear()
	state.notices.clear()
	focused.clear()
	var seats: Array[int] = []
	for index in frame.hands.size():
		if frame.hands[index] < 0:
			continue
		var seat := index + 1
		seats.append(seat)
		state.hands[seat] = frame.hands[index]
		state.set_replica_notice(seat, frame.notices[index])
		if frame.focus[index] >= 0 and frame.focus[index] < ids.size():
			focused[seat] = ids[frame.focus[index]]
	for index in ids.size():
		var slot := state.slots[ids[index]]
		slot.item = frame.station_items[index]
		slot.working = bool(frame.station_working[index])
		slot.timer = frame.station_progress[index]
	state.orders.clear()
	for index in frame.order_recipes.size():
		state.orders.append(State.Ticket.new(state.rules.recipes[frame.order_recipes[index]], frame.order_deadlines[index]))
	kitchen.apply_replica_poses(seats, frame.positions, frame.angles, snap)
