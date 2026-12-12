extends SceneTree

const Game := preload("res://game/game.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Definition := preload("res://game/level_definition.gd")
const RULES_01 := preload("res://levels/level_01/level_01.tres")
const RULES_02 := preload("res://levels/level_02/level_02.tres")

const HOME := "res://ui/home.tscn"
const SELECT := "res://ui/level_select.tscn"
const HUD := "res://ui/gameplay_hud.tscn"
const PAUSE := "res://ui/pause_menu.tscn"
const PRACTICE_RESULT := "res://ui/practice_result.tscn"
const SHIFT_RESULT := "res://ui/shift_result.tscn"

var game: Game
var kitchen: Kitchen
var failures := 0
var prefix := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	prefix = "test_select_%d_" % Time.get_ticks_usec()
	game = load("res://game/game.tscn").instantiate()
	game.record_prefix = prefix
	game.level_definitions = _definitions()
	_write_record(_path(&"level_01"), 300, 3, 210, 2)
	_write_record(_path(&"level_test"), 123, 1, 0, 0)
	root.add_child(game)
	await _frames(4)

	_check(game.screen == Game.Screen.HOME, "starts on the dock")
	_check(game.page.scene_file_path == HOME and game.kitchen == null and game.hud == null,
		"dock loads without gameplay")
	_check(game.level_id == &"level_01", "first registration is the default pick")
	_check(game.records.score(false) == 300, "dock reads the first level record")

	# Level select shows every registration, including the broken ones.
	game.page.get_node("Briefing/Play").pressed.emit()
	await _frames(2)
	_check(game.page.scene_file_path == SELECT, "play opens level select")
	var cards: Array = game.page.get("cards")
	_check(cards.size() == 6, "every registration gets its own card")
	var expected := [true, true, false, false, false, false]
	for index in cards.size():
		_check(cards[index].get("available") == expected[index], "card %d availability" % index)
	_check(cards[3].get("solo").disabled and cards[4].get("solo").disabled and cards[5].get("solo").disabled,
		"invalid cards disable their start buttons")
	_check(game.page.get("selected_id") == &"level_01", "keeps the default selection")
	var first_card: Node = game.page.call("card_for", &"level_01")
	var test_card: Node = game.page.call("card_for", &"level_test")
	_check(first_card.get("record").text.contains("300"), "first level shows its own record")
	_check(test_card.get("record").text.contains("123"), "test level shows its own record")

	# Practice on the injected definition uses its own rules and record file.
	test_card.get("practice").pressed.emit()
	kitchen = game.kitchen
	_check(game.screen == Game.Screen.GAMEPLAY and game.page == null, "practice removes the select page")
	_check(kitchen.state.practice, "practice is untimed")
	_check(is_equal_approx(kitchen.state.rules.duration, 150.0), "test level loads its own rules")
	_check(game.records.score(false) == 123, "switching levels switches the record file")
	_check(_kitchen_count(root) == 1 and _hud_count() == 1, "exactly one kitchen and one HUD")

	await _cook_and_serve(0)
	await _wash()
	_check(kitchen.state.phase == State.Phase.FINISHED, "practice ends after washing the served plate")
	_check(game.page.scene_file_path == PRACTICE_RESULT, "practice result page")
	_check(game.records.score(false) == 123, "practice does not save a record")

	# Returning from a result unloads gameplay and keeps the pick.
	var finished := kitchen
	game.page.get_node("Dialog/Secondary").pressed.emit()
	await _frames(2)
	_check(game.page.scene_file_path == SELECT, "result returns to level select")
	_check(game.kitchen == null and game.hud == null, "returning unloads kitchen and HUD")
	_check(not is_instance_valid(finished), "the finished kitchen is freed after the return")
	_check(_kitchen_count(root) == 0, "no kitchen instance survives the return")
	_check(game.level_id == &"level_test" and game.page.get("selected_id") == &"level_test",
		"the finished level stays selected")

	# The map is drivable: one marker per registration, truck parked at the kept pick.
	var truck: Node2D = game.page.get("truck")
	var stops: Array = game.page.get("markers")
	_check(truck != null and stops.size() == 6, "the map places one marker per registration")
	_check(truck.position.distance_to(stops[1].position) < 120.0, "the truck spawns at the kept pick")

	var parked := truck.position
	await _press(&"move_forward", 18)
	_check(truck.position.y < parked.y - 12.0, "a held direction drives the truck")

	truck.set("velocity", Vector2.ZERO)
	truck.position = Vector2(60.0, 60.0)
	var stranded: Vector2 = truck.position
	await _press(&"move_right", 12)
	_check(truck.position == stranded, "open water blocks the truck")

	truck.set("velocity", Vector2.ZERO)
	truck.position = stops[0].position + Vector2(0.0, 76.0)
	await _frames(3)
	_check(game.page.get("selected_id") == &"level_01", "parking at a marker retargets the card")

	truck.set("velocity", Vector2.ZERO)
	truck.position = stops[4].position + Vector2(0.0, 76.0)
	await _frames(3)
	_check(game.page.get("selected_id") == &"level_01", "a locked marker keeps the previous pick")

	# E hands the focused shift to the game.
	game.page.start_requested.disconnect(Callable(game, "_start_level"))
	var started: Array = []
	game.page.start_requested.connect(func(id: StringName, co_op: bool, practice: bool) -> void:
		started.append([id, co_op, practice]))
	truck.set("velocity", Vector2.ZERO)
	truck.position = stops[1].position + Vector2(0.0, 76.0)
	await _frames(3)
	await _press(&"use_station")
	_check(started.size() == 1 and started[0] == [&"level_test", false, false],
		"E starts the focused shift")
	game.page.start_requested.connect(Callable(game, "_start_level"))

	# Esc and the Back button share the same path back to the dock.
	await _press(&"pause_shift")
	_check(game.page.scene_file_path == HOME, "Esc leaves level select")
	game.page.get_node("Briefing/Play").pressed.emit()
	await _frames(2)
	_check(game.page.scene_file_path == SELECT and game.page.get("selected_id") == &"level_test",
		"reopening the select page keeps the pick")

	game.page.get_node("Back").pressed.emit()
	await _frames(2)
	_check(game.page.scene_file_path == HOME, "back returns to the dock")
	_check(game.kitchen == null and game.hud == null, "the dock holds no gameplay")
	_check(game.level_id == &"level_test" and game.records.score(false) == 123, "dock remembers the pick")

	# The dock shortcut starts the remembered level.
	await _press(&"start_shift")
	kitchen = game.kitchen
	_check(game.screen == Game.Screen.GAMEPLAY and not kitchen.state.practice, "Enter starts the remembered level")
	_check(is_equal_approx(kitchen.state.rules.duration, 150.0), "remembered level keeps its own rules")

	var instance_id := kitchen.get_instance_id()
	await _press(&"restart_shift")
	_check(game.kitchen.get_instance_id() == instance_id, "restart reuses the kitchen instance")
	_check(kitchen.state.served == 0 and kitchen.state.elapsed < 5.0, "restart resets the shift")
	_check(_kitchen_count(root) == 1, "restart does not add a second kitchen")

	var served := 0
	for order in kitchen.state.rules.order_schedule:
		while kitchen.state.elapsed < order.x:
			await process_frame
		await _cook_and_serve(order.y)
		served += 1
		_check(kitchen.state.served == served, "service %d" % served)
		if failures > 0:
			_finish()
			return
		if kitchen.state.phase == State.Phase.RUNNING:
			await _wash()

	_check(kitchen.state.phase == State.Phase.FINISHED, "all scheduled orders end the shift")
	_check(game.page.scene_file_path == SHIFT_RESULT, "shift result page")
	var saved_score := kitchen.state.score
	var saved_stars := kitchen.state.stars()
	_check(saved_score > 0 and saved_stars > 0, "the test shift scores points")

	var saved := ConfigFile.new()
	_check(saved.load(_path(&"level_test")) == OK
		and saved.get_value("best_scores", "solo") == saved_score
		and saved.get_value("best_stars", "solo") == saved_stars, "test level saves its own record")
	var untouched := ConfigFile.new()
	_check(untouched.load(_path(&"level_01")) == OK
		and untouched.get_value("best_scores", "solo") == 300
		and untouched.get_value("best_stars", "solo") == 3, "first level record stays untouched")
	_check(game.records.score(true) == 0, "co-op record is still empty")

	# Co-op on another level swaps the whole gameplay stack.
	game.page.get_node("Dialog/Secondary").pressed.emit()
	await _frames(2)
	_press_card(&"level_01", "co_op_button")
	await _frames(2)
	kitchen = game.kitchen
	_check(kitchen.co_op and kitchen.cooks[2].visible, "co-op starts from the card")
	_check(game.records.score(false) == 300, "the first level reloads its own record")
	_check(_kitchen_count(root) == 1 and _hud_count() == 1, "switching levels keeps one gameplay stack")

	await _press(&"pause_shift")
	_check(game.page.scene_file_path == PAUSE, "pause menu opens")
	var paused_at := kitchen.state.elapsed
	await _frames(60)
	_check(kitchen.shift_paused and kitchen.state.elapsed == paused_at, "pause freezes the shift")
	game.page.get_node("Dialog/Primary").pressed.emit()
	_check(game.page == null and not kitchen.shift_paused, "resume restores gameplay")
	_finish()


func _definitions() -> Array[Definition]:
	var list: Array[Definition] = []
	list.append(load("res://levels/level_01/definition.tres"))

	var test := Definition.new()
	test.id = &"level_test"
	test.title = "Test Shift"
	test.scene_path = "res://levels/level_01/kitchen.tscn"
	test.rules = RULES_02
	list.append(test)

	var duplicate := Definition.new()
	duplicate.id = &"level_01"
	duplicate.title = "Duplicate first shift"
	duplicate.scene_path = "res://levels/level_01/kitchen.tscn"
	duplicate.rules = RULES_01
	list.append(duplicate)

	var missing := Definition.new()
	missing.id = &"level_missing"
	missing.title = "Missing scene"
	missing.scene_path = "res://levels/level_01/missing.tscn"
	missing.rules = RULES_01
	list.append(missing)

	var no_rules := Definition.new()
	no_rules.id = &"level_no_rules"
	no_rules.title = "No rules"
	no_rules.scene_path = "res://levels/level_01/kitchen.tscn"
	list.append(no_rules)

	var bad := Definition.new()
	bad.id = &"level_bad_rules"
	bad.title = "Broken schedule"
	bad.scene_path = "res://levels/level_01/kitchen.tscn"
	var broken := RULES_01.duplicate() as State.Rules
	broken.order_schedule = [Vector2i(10, 0), Vector2i(5, 1)]
	bad.rules = broken
	list.append(bad)
	return list


func _path(id: StringName) -> String:
	return "user://%s%s.cfg" % [prefix, id]


func _write_record(path: String, solo: int, solo_stars: int, co_op: int, co_op_stars: int) -> void:
	var data := ConfigFile.new()
	data.set_value("best_scores", "solo", solo)
	data.set_value("best_stars", "solo", solo_stars)
	data.set_value("best_scores", "co_op", co_op)
	data.set_value("best_stars", "co_op", co_op_stars)
	data.save(path)


func _kitchen_count(node: Node) -> int:
	var count := 1 if node.get_script() == Kitchen else 0
	for child in node.get_children():
		count += _kitchen_count(child)
	return count


func _hud_count() -> int:
	var count := 0
	for child in game.interface.get_children():
		if child.scene_file_path == HUD:
			count += 1
	return count


func _finish() -> void:
	for id in [&"level_01", &"level_test"]:
		var path := _path(id)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("level select result: %d failures" % failures)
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
	_check(kitchen.state.held_item(1) == State.Item.PLATE, "take clean plate")
	await _go(Vector2(0, -0.84))
	await _go(Vector2(0, -1.10))
	while kitchen.state.slots[&"stove"].item in State.CHOPPED:
		await process_frame
	await _use(&"stove")
	_check(kitchen.state.held_item(1) == State.PLATED[0 if recipe == 2 else recipe], "dish plated")
	await _go(Vector2(0, -0.84))
	if recipe == 2:
		await _go(Vector2(0.18, -0.84))
		await _go(Vector2(0.18, 1.22))
		while kitchen.state.slots[&"aux_stove"].item in State.CHOPPED:
			await process_frame
		await _use(&"aux_stove")
		_check(kitchen.state.held_item(1) == State.Item.PLATED_DUO, "second roast assembled on same plate")
		await _go(Vector2(0.18, -0.84))
	await _go(Vector2(4.82, -0.84))
	await _use(&"hatch")


func _load_stove(recipe: int, use_aux := false) -> void:
	var current := kitchen.cooks[1].global_position
	if current.x > 3.5 and current.z > -0.5:
		await _go(Vector2(3.83, current.z))
		await _go(Vector2(3.83, -0.84))
	if current.x > -4.2:
		await _go(Vector2(kitchen.cooks[1].global_position.x, -0.84))
		await _go(Vector2(-4.23, -0.84))
	var ingredient_station: StringName = &"pepper" if recipe == 0 else &"mushroom"
	await _go(Vector2(-4.23, -1.40 if recipe == 0 else 1.64))
	await _use(ingredient_station)
	_check(kitchen.state.held_item(1) == State.RAW[recipe], "take raw food")
	await _go(Vector2(-4.23, -0.84))
	await _go(Vector2(-2.92, -0.84))
	await _go(Vector2(-2.92, -1.10))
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
		if actor_id == 2:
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


func _press_card(level: StringName, button: String) -> void:
	var card: Node = game.page.call("card_for", level)
	card.get(button).pressed.emit()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
