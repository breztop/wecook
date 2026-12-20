extends SceneTree

const Game := preload("res://game/game.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")

var game: Game
var kitchen: Kitchen
var failures := 0
var driver := 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_shift_%d.cfg" % Time.get_ticks_usec()
	game.campaign_path = ""
	root.add_child(game)
	await _frames(4)
	_check(game.page.scene_file_path == "res://ui/home.tscn" and game.kitchen == null and game.hud == null,
		"independent home before any gameplay is loaded")
	game._show_map(true)
	await _press(&"practice_shift", 2)
	kitchen = game.kitchen
	_check(kitchen.stations.size() == 10, "10 stations registered")
	_check(not kitchen.cooks[2].visible, "solo starts with just one actor")
	_check(game.page == null and game.hud.scene_file_path == "res://ui/gameplay_hud.tscn", "independent gameplay HUD")
	_check(kitchen.state.practice and kitchen.state.orders.size() == 1, "T starts untimed practice")
	await _cook_and_serve(0)
	_check(kitchen.state.served == 1 and kitchen.state.score == 0, "practice service is unscored")
	await _wash()
	_check(kitchen.state.phase == State.Phase.FINISHED, "practice ends after washing the served plate")
	_check(game.page.scene_file_path == "res://ui/practice_result.tscn", "practice result")
	_check(game.records.score(false) == 0, "practice does not save a record")
	await _press(&"start_shift")
	_check(kitchen.state.phase == State.Phase.RUNNING and not kitchen.state.practice, "Enter starts scored shift")
	_check(kitchen.state.orders.size() == 1, "first ticket")
	_check(not kitchen.try_interact(1, &"hatch"), "out of range")
	_check(not kitchen.try_interact(2, &"pepper"), "inactive actor")
	await _press(&"pause_shift")
	_check(game.page.scene_file_path == "res://ui/pause_menu.tscn", "independent pause menu")
	var paused_at := kitchen.state.elapsed
	await _frames(120)
	_check(kitchen.shift_paused and kitchen.state.elapsed == paused_at, "pause freezes round")
	game.page.get_node("Dialog/Primary").pressed.emit()
	_check(game.page == null and not kitchen.shift_paused, "pause page resumes via its button")

	var n := 0
	for order in kitchen.state.rules.order_schedule:
		while kitchen.state.elapsed < order.x:
			await process_frame
		await _cook_and_serve(order.y)
		n += 1
		_check(kitchen.state.served == n, "service %d" % n)
		if failures > 0:
			_finish()
			return
		print("served %d at %.2fs; score %d" % [n, kitchen.state.elapsed, kitchen.state.score])
		if kitchen.state.phase == State.Phase.RUNNING:
			await _wash()
			_check(kitchen.state.clean_plates == 2 and kitchen.state.dirty_plates == 0, "plate loop")

	_check(kitchen.state.phase == State.Phase.FINISHED, "all scheduled orders end the shift")
	_check(kitchen.state.score == 1050 and kitchen.state.stars() == 3, "three stars and exact score")
	_check(kitchen.state.missed == 0 and kitchen.state.unserved == 0, "all tickets resolved")
	_check(kitchen.state.served_by_recipe.get(kitchen.state.rules.recipes[2], 0) == 2, "two combos counted")
	_check(game.page.scene_file_path == "res://ui/shift_result.tscn"
		and game.page.get_node("Dialog/Heading").text == "Shift cleared", "independent success screen")
	var saved := ConfigFile.new()
	_check(saved.load(game.record_path) == OK and saved.get_value("best_scores", "solo") == 1050
		and saved.get_value("best_stars", "solo") == 3, "saved record")
	var completed_kitchen := kitchen
	game.page.get_node("Dialog/Secondary").pressed.emit()
	_check(game.page.scene_file_path == "res://ui/home.tscn" and game.kitchen == null and game.hud == null,
		"return to home unloads gameplay")
	_check(not completed_kitchen.is_inside_tree(), "finished level is removed from the scene tree")
	game.page.get_node("Briefing/Play").pressed.emit()
	game.page.get_node("Briefing/CoOp").pressed.emit()
	kitchen = game.kitchen
	_check(kitchen.state.clean_plates == 2 and kitchen.state.served == 0, "new kitchen starts with reset gameplay")
	_check(kitchen.co_op and kitchen.cooks[2].visible and kitchen.state.hands.size() == 2, "co-op starts")

	var actor1 := kitchen.cooks[1].global_position
	await _go(Vector2(1.24, 1.35), 2, true)
	await _go(Vector2(2.45, -0.84), 2)
	await _use(&"plates", 1, 2)
	_check(kitchen.state.held_item(2) == State.Item.PLATE and kitchen.state.held_item(1) == State.Item.EMPTY, "P2 uses plate rack independently")
	_check(kitchen.cooks[1].global_position.slide(Vector3.UP).distance_to(actor1.slide(Vector3.UP)) < 0.01, "P2 arrows leave P1 still")
	await _press(&"restart_shift")
	_check(kitchen.state.held_item(2) == State.Item.EMPTY and kitchen.state.clean_plates == 2, "restart resets both actors")

	# Prepare a roast, allow it to burn, and recover using real station inputs.
	await _load_stove(0)
	await _frames(ceili((kitchen.state.rules.cook_time + kitchen.state.rules.burn_grace) * 60.0) + 8)
	_check(kitchen.state.slots[&"stove"].item == State.Item.BURNT, "burnt stove")
	await _use(&"stove")
	_check(kitchen.state.held_item(1) == State.Item.BURNT, "pick up burned food")
	await _go(Vector2(0, -0.84))
	await _go(Vector2(4.08, -0.84))
	await _go(Vector2(4.17, 1.06))
	await _use(&"waste")
	_check(kitchen.state.held_item(1) == State.Item.EMPTY, "discard burned food")
	while kitchen.state.phase == State.Phase.RUNNING:
		await process_frame
	_check(kitchen.state.missed == 6 and kitchen.state.unserved == 1, "expired and pending counted separately")
	_check(game.page.get_node("Dialog/Heading").text == "Target missed", "failure screen")
	game.page.get_node("Dialog/Primary").pressed.emit()
	_check(game.page == null and kitchen.state.phase == State.Phase.RUNNING and kitchen.co_op,
		"result page restarts the same mode via its button")
	_finish()


func _finish() -> void:
	if FileAccess.file_exists(game.record_path):
		DirAccess.remove_absolute(game.record_path)
	print("level 01 result: %d failures" % failures)
	quit(1 if failures else 0)


func _cook_and_serve(recipe: int) -> void:
	await _load_stove(0 if recipe == 2 else recipe)
	if recipe == 2:
		await _load_stove(1, true)
		await _go(Vector2(0.18, -0.84))
		await _go(Vector2(0.0, -0.84))
	await _go(Vector2(0, -0.84))
	await _go(Vector2(2.45, -0.84))
	await _use(&"plates")
	_check(kitchen.state.held_item(driver) == State.Item.PLATE, "take clean plate")
	await _go(Vector2(0, -0.84))
	await _go(Vector2(0, -1.10))
	while kitchen.state.slots[&"stove"].item in State.CHOPPED:
		await process_frame
	await _use(&"stove")
	_check(kitchen.state.held_item(driver) == State.PLATED[0 if recipe == 2 else recipe], "dish plated")
	await _go(Vector2(0, -0.84))
	if recipe == 2:
		await _go(Vector2(0.18, -0.84))
		await _go(Vector2(0.18, 1.22))
		while kitchen.state.slots[&"aux_stove"].item in State.CHOPPED:
			await process_frame
		await _use(&"aux_stove")
		_check(kitchen.state.held_item(driver) == State.Item.PLATED_DUO, "second roast assembled on same plate")
		await _go(Vector2(0.18, -0.84))
	await _go(Vector2(4.82, -0.84))
	await _use(&"hatch")


func _load_stove(recipe: int, use_aux := false) -> void:
	var current := kitchen.cooks[driver].global_position
	if current.x > 3.5 and current.z > -0.5:
		await _go(Vector2(3.83, current.z))
		await _go(Vector2(3.83, -0.84))
	if current.x > -4.2:
		await _go(Vector2(kitchen.cooks[driver].global_position.x, -0.84))
		await _go(Vector2(-4.23, -0.84))
	var ingredient_station: StringName = &"pepper" if recipe == 0 else &"mushroom"
	await _go(Vector2(-4.23, -1.40 if recipe == 0 else 1.64))
	await _use(ingredient_station)
	_check(kitchen.state.held_item(driver) == State.RAW[recipe], "take raw food")
	await _go(Vector2(-4.23, -0.84))
	await _go(Vector2(-2.92, -0.84))
	await _go(Vector2(-2.92, -1.10))
	if kitchen.networked:
		await _use(&"prep", 78)
	else:
		await _use(&"prep", 20)
		var prep := kitchen.state.slots[&"prep"]
		var progress := prep.timer
		await _frames(12)
		_check(prep.timer == progress and prep.item == State.RAW[recipe], "chopping stops on key release")
		await _use(&"prep", 75)
		_check(prep.item == State.CHOPPED[recipe], "hold chops")
	await _use(&"prep")
	await _go(Vector2(-2.92, -0.84))
	var stove := &"aux_stove" if use_aux else &"stove"
	var x := 0.18 if use_aux else 0.0
	await _go(Vector2(x, -0.84))
	await _go(Vector2(x, 1.22 if use_aux else -1.10))
	await _use(stove)
	_check(kitchen.state.slots[stove].item == State.CHOPPED[recipe], "stove accepts chopped food")


func _wash() -> void:
	await _go(Vector2(3.83, -0.84))
	await _go(Vector2(3.83, 1.64))
	await _use(&"sink", 113)


func _go(where: Vector2, actor_id: int = 1, x_first: bool = false) -> void:
	for axis in ([0, 1] if x_first else [1, 0]):
		var actions: Array = [&"move_left", &"move_right"] if axis == 0 else [&"move_forward", &"move_back"]
		if kitchen.networked:
			actor_id = driver
		elif actor_id == 2:
			actions.assign([StringName(str(actions[0]) + "_p2"), StringName(str(actions[1]) + "_p2")])
		for i in 190:
			var position := kitchen.cooks[actor_id].global_position
			var velocity := kitchen.cooks[actor_id].velocity
			var slot: int = 0 if axis == 0 else 2
			var gap: float = where[axis] - position[slot]
			var stopping := velocity[slot] * absf(velocity[slot]) / 76.0
			Input.action_release(actions[0])
			Input.action_release(actions[1])
			if absf(gap) < 0.035 and absf(velocity[slot]) < 0.65:
				break
			if absf(gap - stopping) > 0.026:
				Input.action_press(actions[0] if gap - stopping < 0.0 else actions[1])
			await process_frame
			if i == 189:
				_check(false, "path to %s blocked at %s" % [where, position])
		Input.action_release(actions[0])
		Input.action_release(actions[1])
		await _frames(2)


func _use(station: StringName, frames: int = 1, actor: int = 1) -> void:
	_check(kitchen.focused.get(actor, &"") == station,
		"focus %s (got %s at %s)" % [station, kitchen.focused.get(actor, &""), kitchen.cooks[actor].global_position])
	await _press(kitchen.controls.use_action(actor), frames)


func _press(action: StringName, frames: int = 1) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
