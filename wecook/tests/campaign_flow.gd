extends "res://tests/level_01_flow.gd"

const Catalog := preload("res://levels/catalog.gd")


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_prefix = "user://test_campaign_%d_" % Time.get_ticks_usec()
	game.campaign_path = ""
	root.add_child(game)
	game._show_map(true)
	var start := 2
	var single := "--single" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			start = clampi(arg.trim_prefix("--from=").to_int() - 1, 2, Catalog.NAMES.size()-1)
	var stop := start+1 if single else Catalog.NAMES.size()
	for index in range(start if single else 0, stop):
		game.page.park(index)
		_check(game.page.selected == index and game.page.valid, "select %d" % (index + 1))
		game.page.get_node("Briefing/Practice").pressed.emit()
		_check(game.kitchen.state.practice and game.kitchen.stations.size() >= 10, "practice layout")
		game._show_home()
		game._show_map(true)
	game.page.park(start)
	game.page.get_node("Briefing/Solo").pressed.emit()
	for index in range(start, stop):
		kitchen = game.kitchen
		var state := kitchen.state
		var rules := state.rules
		_check(game._level_index == index and game.records.score(false) == 0, "separate scores")
		_check(kitchen.scene_file_path == Catalog.folder(index) + "kitchen.tscn", "selected kitchen")
		_check(game.hud.top.get_node("LevelBadge/Level").text == "%02d" % (index + 1), "HUD number")
		await _frames(3)
		if index == 2:
			await _sushi_shift()
		else:
			await _service()
		print("Level ", index + 1, " served ", state.served, " score ", state.score, " time ", state.elapsed)
		_check(state.phase == State.Phase.FINISHED and state.served >= rules.minimum_deliveries and state.stars() == 3, "three stars")
		if failures:
			quit(1)
			return
		game.page.get_node("Dialog/Secondary").pressed.emit()
		if index+1 < stop:
			game._show_map(true)
			game.page.park(index+1)
			game.page.get_node("Briefing/Solo").pressed.emit()
		DirAccess.remove_absolute(game.record_prefix + "%02d.cfg" % (index + 1))
	print("campaign checks: %d failures" % failures)
	quit(int(failures != 0))


const R := State.Recipe
const Item := State.Item


# Exercise every recipe against the actual scene and its moving stations.
# Walk/carry and docking are covered separately in motion_flow.
func _service() -> void:
	var state := kitchen.state
	kitchen.set_physics_process(false)
	for _ticket in state.rules.order_schedule:
		if state.orders.is_empty() and state.rules.round_ends.is_empty():
			_elapse(_ticket.x - state.elapsed + 0.01)
		if state.rules.duration - state.elapsed < 21:
			_elapse(state.rules.duration)
			await process_frame
			break
		_check(not state.orders.is_empty(), "next order available")
		var mask: int = state.orders[0].recipe.components
		var previous := state.served
		if mask >= 2097152:
			_bake(mask)
		else:
			_plate(mask)
		_check(state.matching_order(state.held_item(1)) >= 0, "complete plate for mask %d" % mask)
		_work(&"hatch")
		if state.phase == State.Phase.RUNNING and state.slots.has(&"oven") and state.slots[&"oven"].item == Item.TRAY_0:
			_work(&"oven")
			for id in state.slots:
				if state.slots[id].kind == State.Kind.PIZZA_TRAY:
					_work(id)
					break
		_check(state.served == previous+1 and state.food_burned == 0, "order served")
		if failures:
			quit(1)
			await process_frame
			return
		if state.phase == State.Phase.RUNNING and not state.rules.auto_plates:
			_work(&"returns")
			_work(&"sink", state.rules.wash_time)
		await process_frame
	if state.phase == State.Phase.RUNNING:
		_elapse(state.rules.duration)
		await process_frame


func _plate(mask: int) -> void:
	var state := kitchen.state
	var cooked: Array[StringName] = []
	if mask & (R.RICE | R.PASTA):
		_work(&"rice" if mask & R.RICE else &"pasta")
		_work(&"stove")
		cooked.append(&"stove")
	for part in [262144,R.SAUCE,R.BEEF,R.SEARED_FISH,R.SEARED_SHRIMP,R.SAUTEED_MUSHROOM,R.FRIES,R.NUGGETS]:
		if not mask & part:
			continue
		var supply := {262144:&"chicken", R.SAUCE:&"tomato", R.BEEF:&"beef", R.SEARED_FISH:&"fish", R.SEARED_SHRIMP:&"shrimp",
			R.SAUTEED_MUSHROOM:&"mushroom", R.FRIES:&"potato", R.NUGGETS:&"chicken"}
		var appliance := "fryer" if part & (R.FRIES | R.NUGGETS) else "pan"
		var id := StringName(appliance + ("_2" if cooked.has(appliance) else ""))
		_cut(supply[part])
		_work(id)
		cooked.append(id)
	_work(&"drain" if state.drained_plates else &"plates")
	_work(&"work")
	for part in [1048576,R.SHRIMP,R.LETTUCE,R.TOMATO,R.FISH,R.CUCUMBER]:
		if mask & part:
			_cut({1048576:&"cheese",R.SHRIMP:&"shrimp",R.LETTUCE:&"lettuce", R.TOMATO:&"tomato", R.FISH:&"fish", R.CUCUMBER:&"cucumber"}[part])
			_work(&"work")
	_work(&"work")
	if mask & 524288:
		_work(&"bun")
	if mask & R.NORI:
		_work(&"nori")
	if mask & R.WRAP:
		_work(&"wrap")
	if not cooked.is_empty():
		_elapse(state.rules.boil_time if &"stove" in cooked else state.rules.cook_time)
	for id in cooked:
		_work(id)


const BATCHES := {
	2097152: ["oven", "dough", "tomato", "cheese"],
	4194304: ["oven", "dough", "tomato", "cheese", "sausage"],
	8388608: ["oven", "dough", "tomato", "cheese", "chicken"],
	16777216: ["griddle", "flour", "egg"],
	33554432: ["griddle", "flour", "egg", "chocolate"],
	67108864: ["oven", "flour", "egg", "honey"],
	134217728: ["oven", "flour", "egg", "honey", "chocolate"],
	268435456: ["oven", "flour", "egg", "honey", "carrot"],
	536870912: ["steam", "flour", "beef"],
	1073741824: ["steam", "flour", "carrot"],
	2147483648: ["steam", "fish"],
	4294967296: ["steam", "flour", "shrimp"],
}


func _bake(mask: int) -> void:
	var state := kitchen.state
	var steps: Array = BATCHES[mask]
	var cooker := StringName(steps[0])
	var pizza: bool = steps[1] == "dough"
	var direct: bool = steps[1] == "fish"
	var assembly := &"mixer"
	if pizza:
		for id in state.slots:
			if state.slots[id].kind == State.Kind.PIZZA_TRAY:
				assembly = id
				break
	for part in steps.slice(1):
		if part in ["flour","egg"]:
			_work(part)
		else:
			_cut(part)
		if not direct:
			_work(assembly)
	if pizza:
		_work(assembly)
	elif not direct:
		_elapse(state.rules.mix_time + 0.01)
		_work(&"mixer")
	_work(cooker)
	if not direct and not pizza:
		_work(&"mixer")
	_elapse(maxf(state.rules.bake_time, state.rules.steam_time)+0.01)
	_work(&"drain" if state.drained_plates else &"plates")
	_work(cooker)


func _cut(id: StringName) -> void:
	_work(id)
	_work(&"prep", kitchen.state.rules.chop_time)
	_work(&"prep")


func _elapse(delta: float) -> void:
	if delta > 0:
		kitchen.advance_work(delta, {})
		kitchen.refresh_world()


func _work(id: StringName, duration := 0.0) -> void:
	const Storm := preload("res://levels/level_06/storm_state.gd")
	if kitchen.state is Storm and kitchen.state.elapsed >= Storm.LANDED:
		var supplies := {&"fish": Item.FISH, &"rice": Item.RICE, &"nori": Item.NORI, &"cucumber": Item.CUCUMBER}
		if id in supplies:
			for tick in Storm.FEED.size():
				for track in Storm.TRACKS:
					for cell in track:
						if kitchen.state.slots[cell].item == supplies[id] and _approach(cell, duration):
							return
				_elapse(Storm.STEP)
			_check(false, "missing belt supply %s" % id)
			return
	# A rail can be over the gorge or turning away from the aisle.
	# Wait for a reachable pose without changing its phase or bypassing Use.
	var target := kitchen.stations[id]
	for attempt in 65:  # A full 16-second lift cycle including both endpoints.
		if _approach(id,duration):
			return
		if not kitchen.motion or not kitchen.state.can_use(1,id):
			break
		if target.kind==State.Kind.CRATE:
			for other in kitchen.stations.values():
				if other!=target and other.kind==target.kind and other.crate_item==target.crate_item:
					if _approach(other.station_id,duration):
						return
		_elapse(0.25)
	_check(false,"level %d cannot work at %s with %s, slot %s" % [game._level_index+1,id,
		State.ITEM_NAMES[kitchen.state.held_item(1)],State.ITEM_NAMES[kitchen.state.slots[id].item]])


func _approach(id: StringName, duration: float) -> bool:
	var station := kitchen.stations[id]
	var cook := kitchen.cooks[1]
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var at: Vector3 = station.position + dir*1.03
		if not kitchen.flight._clear(at):
			continue
		cook.position = at
		cook.face(-dir)
		if kitchen.target_for(cook) != id:
			continue
		if kitchen.state.can_use(1,id) and kitchen.try_interact(1,id):
			if duration > 0:
				kitchen.advance_work(duration+0.001,{1:id})
			kitchen.refresh_world()
			return true
	return false
