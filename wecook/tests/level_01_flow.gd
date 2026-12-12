extends SceneTree

## Drives level one with real key presses: walk to a station, press Use, and
## check what the kitchen did. Level one only chops, has no sink and no stove,
## so plates sit on the island at the start and come back by the hatch.

const Game := preload("res://game/game.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")

## Walking lanes. The top row and the island leave a lane at z = -1.4, the island
## and the bottom row leave one at z = 1.4, and the open floor either side of the
## island at x = -4.6 and x = 4.6 joins them.
const TOP_LANE := -1.4
const BOTTOM_LANE := 1.4
const ISLAND_LANE := 1.3
const LEFT_CORRIDOR := -4.6
const RIGHT_CORRIDOR := 4.6

const FISH_CRATE := Vector2(-5.55, TOP_LANE)
const SHRIMP_CRATE := Vector2(5.55, TOP_LANE)
const BOARD_LEFT := Vector2(-5.55, BOTTOM_LANE)
const BOARD_RIGHT := Vector2(5.55, BOTTOM_LANE)
const ISLAND_LEFT := Vector2(-2.475, ISLAND_LANE)
const ISLAND_RIGHT := Vector2(2.475, ISLAND_LANE)
const PLATE_RETURN := Vector2(2.65, TOP_LANE)
const HATCH := Vector2(1.0, TOP_LANE)

var game: Game
var kitchen: Kitchen
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_shift_%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _frames(4)
	_check(game.page.scene_file_path == "res://ui/home.tscn" and game.kitchen == null and game.hud == null,
		"independent home before any gameplay is loaded")

	await _press(&"practice_shift", 2)
	kitchen = game.kitchen
	_check(kitchen.stations.size() == 12, "12 stations registered")
	_check(not kitchen.cooks[2].visible, "solo starts with just one actor")
	_check(game.page == null and game.hud.scene_file_path == "res://ui/gameplay_hud.tscn",
		"independent gameplay HUD")
	_check(kitchen.state.practice and kitchen.state.orders.size() == 1, "T starts untimed practice")
	_check(kitchen.state.clean_plates == 0, "every plate starts on the island")

	await _serve_dish(0)
	_check(kitchen.state.served == 1 and kitchen.state.score == 0, "practice service is unscored")
	_check(kitchen.state.phase == State.Phase.FINISHED, "practice ends on delivery because level one has no sink")
	_check(game.page.scene_file_path == "res://ui/practice_result.tscn", "practice result")
	_check(game.records.score(false) == 0, "practice does not save a record")

	await _press(&"start_shift")
	_check(kitchen.state.phase == State.Phase.RUNNING and not kitchen.state.practice,
		"Enter starts scored shift")
	_check(kitchen.state.orders.size() == 1 and kitchen.state.clock_held(),
		"first ticket arrives and the clock waits for it")
	_check(not kitchen.try_interact(1, &"hatch"), "out of range")
	_check(not kitchen.try_interact(2, &"fish"), "inactive actor")

	await _press(&"pause_shift")
	_check(game.page.scene_file_path == "res://ui/pause_menu.tscn", "independent pause menu")
	var paused_at := kitchen.state.elapsed
	await _frames(120)
	_check(kitchen.shift_paused and kitchen.state.elapsed == paused_at, "pause freezes round")
	game.page.get_node("Dialog/Primary").pressed.emit()
	_check(game.page == null and not kitchen.shift_paused, "pause page resumes via its button")

	var served := 0
	while kitchen.state.phase == State.Phase.RUNNING and served < 12:
		while kitchen.state.orders.is_empty() and kitchen.state.phase == State.Phase.RUNNING:
			await process_frame
		if kitchen.state.phase != State.Phase.RUNNING:
			break
		var index := kitchen.state.rules.recipes.find(kitchen.state.orders[0].recipe)
		await _serve_dish(index)
		served += 1
		print("served %d at %.2fs; score %d" % [served, kitchen.state.elapsed, kitchen.state.score])
		if failures > 0:
			_finish()
			return

	_check(kitchen.state.phase == State.Phase.FINISHED, "all scheduled orders end the shift")
	_check(kitchen.state.served == kitchen.state.rules.order_schedule.size(),
		"every scheduled ticket was served")
	_check(kitchen.state.missed == 0 and kitchen.state.unserved == 0, "all tickets resolved")
	_check(kitchen.state.score == 810 and kitchen.state.stars() == 3, "three stars and exact score")
	_check(game.page.scene_file_path == "res://ui/shift_result.tscn"
		and game.page.get_node("Dialog/Heading").text == "Shift cleared", "independent success screen")
	var saved := ConfigFile.new()
	_check(saved.load(game.record_path) == OK and saved.get_value("best_scores", "solo") == 810
		and saved.get_value("best_stars", "solo") == 3, "saved record")

	var completed_kitchen := kitchen
	game.page.get_node("Dialog/Secondary").pressed.emit()
	_check(game.page.scene_file_path == "res://ui/level_select.tscn" and game.kitchen == null and game.hud == null,
		"return to level select unloads gameplay")
	_check(not completed_kitchen.is_inside_tree(), "finished level is removed from the scene tree")
	_check(game.page.get("selected_id") == &"level_01", "level select keeps the finished level")

	_press_card(&"level_01", "co_op_button")
	kitchen = game.kitchen
	_check(kitchen.state.clean_plates == 0 and kitchen.state.served == 0, "new kitchen starts with reset gameplay")
	_check(kitchen.co_op and kitchen.cooks[2].visible and kitchen.state.hands.size() == 2, "co-op starts")

	var actor1 := kitchen.cooks[1].global_position
	await _go(ISLAND_RIGHT, 2)
	await _use(&"island_d", 1, 2)
	_check(kitchen.state.held_item(2) == State.PLATE and kitchen.state.held_item(1) == State.EMPTY,
		"P2 takes an island plate independently")
	_check(kitchen.cooks[1].global_position.slide(Vector3.UP).distance_to(actor1.slide(Vector3.UP)) < 0.01,
		"P2 arrows leave P1 still")
	await _press(&"restart_shift")
	_check(kitchen.state.held_item(2) == State.EMPTY and kitchen.state.clean_plates == 0,
		"restart resets both actors")
	_finish()


func _finish() -> void:
	if FileAccess.file_exists(game.record_path):
		DirAccess.remove_absolute(game.record_path)
	print("level 01 result: %d failures" % failures)
	quit(1 if failures else 0)


## Cooks one ticket end to end: crate, board, plate, hatch.
func _serve_dish(recipe_index: int) -> void:
	var recipe := kitchen.state.rules.recipes[recipe_index]
	var ingredient_id: StringName = recipe.components[0]
	var left := ingredient_id == &"fish"
	var crate := &"fish" if left else &"shrimp"
	var board := &"board_a" if left else &"board_d"
	var counter := &"island_a" if left else &"island_d"
	var crate_front := FISH_CRATE if left else SHRIMP_CRATE
	var board_front := BOARD_LEFT if left else BOARD_RIGHT
	var counter_front := ISLAND_LEFT if left else ISLAND_RIGHT
	var raw := _single(ingredient_id, Ingredient.RAW)
	var cut := _single(ingredient_id, Ingredient.CUT)
	var dish := State.plated(1 << kitchen.state.rules.ingredient_index(ingredient_id))

	await _travel(crate_front)
	await _use(crate)
	_check(kitchen.state.held_item(1) == raw, "take raw food")

	await _travel(board_front)
	await _chop(board, raw, cut)
	_check(kitchen.state.held_item(1) == cut, "pick up the chopped ingredient")

	await _travel(counter_front)
	var slot := kitchen.state.slots[counter]
	if slot.item == State.PLATE:
		await _use(counter)
		_check(slot.item == dish and kitchen.state.held_item(1) == State.EMPTY,
			"the island plate takes the ingredient")
		await _use(counter)
	else:
		await _use(counter)
		_check(slot.item == cut and kitchen.state.held_item(1) == State.EMPTY,
			"the chopped ingredient waits on the bench")
		await _travel(PLATE_RETURN)
		while kitchen.state.clean_plates == 0 and kitchen.state.phase == State.Phase.RUNNING:
			await process_frame
		await _use(&"plates")
		_check(kitchen.state.held_item(1) == State.PLATE, "take a returned plate")
		await _travel(counter_front)
		await _use(counter)
	_check(kitchen.state.held_item(1) == dish, "dish plated")

	await _travel(HATCH)
	await _use(&"hatch")


## Places the ingredient, checks that releasing Use stops the timer, then holds
## until the board reports the chopped form.
func _chop(board: StringName, raw: int, cut: int) -> void:
	var slot := kitchen.state.slots[board]
	var action := kitchen.controls.use_action(1)
	_check(kitchen.focused.get(1, &"") == board, "focus %s" % board)
	Input.action_press(action)
	await _frames(15)
	Input.action_release(action)
	await _frames(2)
	_check(slot.item == raw, "the board takes the raw ingredient")
	var progress := slot.timer
	await _frames(12)
	_check(slot.timer == progress and slot.item == raw, "chopping stops on key release")
	Input.action_press(action)
	for i in 900:
		if slot.item == cut:
			break
		await process_frame
	Input.action_release(action)
	await _frames(2)
	_check(slot.item == cut, "hold chops")
	await _use(board)


func _single(id: StringName, form: int) -> int:
	return State.single(kitchen.state.rules.ingredient_index(id), form)


## Routes between the two lanes through the nearer side corridor. Each leg moves
## on one axis only, so the cook never cuts across the island.
func _travel(target: Vector2) -> void:
	var position := kitchen.cooks[1].global_position
	var current := Vector2(position.x, position.z)
	if (current.y < 0.0) == (target.y < 0.0):
		await _go(target)
		return
	var corridor := LEFT_CORRIDOR if (current.x + target.x) * 0.5 < 0.0 else RIGHT_CORRIDOR
	# Sideways first while still in the current lane, then across, then in.
	await _axis(0, corridor)
	await _axis(1, target.y)
	await _axis(0, target.x)


func _go(where: Vector2, actor_id: int = 1, x_first: bool = false) -> void:
	for axis in ([0, 1] if x_first else [1, 0]):
		await _axis(axis, where[axis], actor_id)


## Walks one axis until the cook reaches `target` on it. The key stays held and
## is released once the remaining gap matches the stopping distance, because
## releasing early every frame makes the cook coast back and forth past the mark.
func _axis(axis: int, target: float, actor_id: int = 1) -> void:
	var actions: Array = [&"move_left", &"move_right"] if axis == 0 else [&"move_forward", &"move_back"]
	if actor_id == 2:
		actions.assign([StringName(str(actions[0]) + "_p2"), StringName(str(actions[1]) + "_p2")])
	var slot: int = 0 if axis == 0 else 2
	var held := -1
	for i in 240:
		var position := kitchen.cooks[actor_id].global_position
		var velocity := kitchen.cooks[actor_id].velocity
		var gap: float = target - position[slot]
		var stopping := velocity[slot] * absf(velocity[slot]) / 76.0
		if absf(gap) < 0.06 and absf(velocity[slot]) < 1.2:
			break
		var want := 0 if gap - stopping < 0.0 else 1
		if want != held:
			if held >= 0:
				Input.action_release(actions[held])
			Input.action_press(actions[want])
			held = want
		await process_frame
		if i == 239:
			_check(false, "axis %d to %.2f blocked at %s" % [axis, target, position])
	if held >= 0:
		Input.action_release(actions[held])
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
