extends "res://tests/level_01_flow.gd"

const Catalog := preload("res://levels/catalog.gd")


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_prefix = "user://test_campaign_%d_" % Time.get_ticks_usec()
	game.campaign_path = ""
	root.add_child(game)
	game._show_map(true)
	for index in Catalog.NAMES.size():
		game.page.park(index)
		_check(game.page.selected == index and game.page.valid, "select %d" % (index + 1))
		game.page.get_node("Briefing/Practice").pressed.emit()
		_check(game.kitchen.state.practice and game.kitchen.stations.size() >= 10, "practice layout")
		game._show_home()
		game._show_map(true)
	var start := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			start = clampi(arg.trim_prefix("--from=").to_int() - 1, 2, 9)
	game.page.park(start)
	game.page.get_node("Briefing/Solo").pressed.emit()
	for index in range(start, Catalog.NAMES.size()):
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
		if index < 9:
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
		if state.rules.duration - state.elapsed < 21:
			_elapse(state.rules.duration)
			await process_frame
			break
		_check(not state.orders.is_empty(), "next order available")
		var mask: int = state.orders[0].recipe.components
		var previous := state.served
		var cooked: Array[StringName] = []
		if mask & (R.RICE | R.PASTA):
			_work(&"rice" if mask & R.RICE else &"pasta")
			_work(&"stove")
			cooked.append(&"stove")
		for part in [R.SAUCE,R.BEEF,R.SEARED_FISH,R.SEARED_SHRIMP,R.SAUTEED_MUSHROOM,R.FRIES,R.NUGGETS]:
			if not mask & part:
				continue
			var supply := {R.SAUCE:&"tomato", R.BEEF:&"beef", R.SEARED_FISH:&"fish", R.SEARED_SHRIMP:&"shrimp",
				R.SAUTEED_MUSHROOM:&"mushroom", R.FRIES:&"potato", R.NUGGETS:&"chicken"}
			var appliance := "fryer" if part & (R.FRIES | R.NUGGETS) else "pan"
			var id := StringName(appliance + ("_2" if cooked.has(appliance) else ""))
			_cut(supply[part])
			_work(id)
			cooked.append(id)
		_work(&"drain" if state.drained_plates else &"plates")
		_work(&"work")
		for part in [R.LETTUCE,R.TOMATO,R.FISH,R.CUCUMBER]:
			if mask & part:
				_cut({R.LETTUCE:&"lettuce", R.TOMATO:&"tomato", R.FISH:&"fish", R.CUCUMBER:&"cucumber"}[part])
				_work(&"work")
		_work(&"work")
		if mask & R.NORI:
			_work(&"nori")
		if mask & R.WRAP:
			_work(&"wrap")
		if not cooked.is_empty():
			_elapse(state.rules.boil_time if &"stove" in cooked else state.rules.cook_time)
		for id in cooked:
			_work(id)
		_check(state.matching_order(state.held_item(1)) >= 0, "complete plate for mask %d" % mask)
		_work(&"hatch")
		_check(state.served == previous+1 and state.food_burned == 0, "order served")
		if failures:
			quit(1)
			await process_frame
			return
		if state.phase == State.Phase.RUNNING:
			_work(&"returns")
			_work(&"sink", state.rules.wash_time)
		await process_frame


func _cut(id: StringName) -> void:
	_work(id)
	_work(&"prep", kitchen.state.rules.chop_time)
	_work(&"prep")


func _elapse(delta: float) -> void:
	if delta > 0:
		kitchen.advance_work(delta, {})
		kitchen.refresh_world()


func _work(id: StringName, duration := 0.0) -> void:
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
			return
	_check(false,"level %d cannot work at %s with %s, slot %s" % [game._level_index+1,id,
		State.ITEM_NAMES[kitchen.state.held_item(1)],State.ITEM_NAMES[kitchen.state.slots[id].item]])
