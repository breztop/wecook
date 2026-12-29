extends SceneTree

const Game := preload("res://game/game.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")

var game: Game
var kitchen: Kitchen
var failures := 0
var driver := 1


func _initialize() -> void:
	# Movement and interaction steps count frames against the physics clock.
	if Engine.max_fps == 0:
		Engine.max_fps = Engine.physics_ticks_per_second
	call_deferred("_run")


func _run() -> void:
	await _test_sushi(0)


func _test_sushi(index: int) -> void:
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.record_prefix = "user://test_%d_" % Time.get_ticks_usec()
	game.record_path = game.record_prefix + "01.cfg"
	game.level_02_record_path = game.record_prefix + "02.cfg"
	root.add_child(game)
	await _frames(4)
	_check(game.kitchen == null and game.page is Game.Home, "home")
	game._show_map(true)
	game.page.park(index)
	await _press(&"practice_shift", 2)
	kitchen = game.kitchen
	_check(kitchen.state.practice and not kitchen.cooks[2].visible, "solo practice")
	_check(kitchen.follow_actor == 1 and kitchen._solo_camera_follow and kitchen.stations.size() > 10, "room and solo camera")
	_check(
		kitchen.state.orders.size() == 1 and not game.hud.cards[0].get_node("Patience").visible,
		"untimed practice order"
	)
	await _make_sushi(0)
	_check(
		(
			kitchen.state.served == 1
			and kitchen.state.phase == State.Phase.FINISHED
			and game.records.score(false) == 0
		),
		"practice served"
	)
	if "--smoke" in OS.get_cmdline_user_args():
		print("Cooperative level 01 first real sushi: %d failures" % failures)
		game.queue_free()
		await process_frame
		quit(int(failures != 0))
		return
	await _press(&"start_shift")
	_check(not kitchen.state.practice and kitchen.state.phase == State.Phase.RUNNING, "new shift")
	_check(not kitchen.try_interact(1, &"hatch") and not kitchen.try_interact(2, &"prep"), "actor and range")
	await _press(&"pause_shift")
	var paused_at := kitchen.state.elapsed
	await _frames(30)
	_check(kitchen.shift_paused and kitchen.state.elapsed == paused_at, "pause")
	game.page.get_node("Dialog/Primary").pressed.emit()
	await _sushi_shift()
	_check(game.page is Game.ShiftResult and game.records.stars(false) == 3, "result and score")
	_check(not FileAccess.file_exists(game.record_prefix + "%02d.cfg" % (index + 1)), "in-memory score")
	game.page.get_node("Dialog/Secondary").pressed.emit()
	_check(game.page is Game.MapPage and game.testing and game.kitchen == null, "return to test map")
	_check(game.record_for(index).stars(false) == 3, "keep score in session")
	game._show_map(true)
	game.page.park(index)
	game._start_shift(true)
	kitchen = game.kitchen
	_check(kitchen.cooks[2].visible and kitchen.follow_actor == 0, "shared camera")
	driver = 2
	await _sushi_visit(&"plates")
	_check(
		kitchen.state.held_item(2) == State.Item.PLATE and kitchen.state.held_item(1) == State.Item.EMPTY,
		"independent P2"
	)
	await _press(&"restart_shift")
	_check(kitchen.state.held_item(2) == State.Item.EMPTY and kitchen.state.clean_plates == 2, "restart")
	print("level %02d result: %d failures" % [index + 1, failures])
	quit(int(failures != 0))


func _sushi_shift() -> void:
	var state := kitchen.state
	# A single cook can earn three stars without clearing the doubled duo schedule.
	while state.phase == State.Phase.RUNNING and state.rules.duration - state.elapsed > 18:
		_check(not state.orders.is_empty(), "no idle time between orders")
		var before := state.served
		var ticket = state.orders.back()
		for candidate in state.orders:
			if candidate.expires_at - state.elapsed > 21:
				ticket = candidate
				break
		if not state.rules.auto_plates and before > 0:
			for candidate in state.orders:
				if candidate.recipe.components == State.Recipe.SHRIMP and candidate.expires_at - state.elapsed > 15:
					ticket = candidate
					break
		if ticket.recipe.components & State.Recipe.RICE and state.rules.duration - state.elapsed < (29 if not state.rules.auto_plates else 21):
			break
		await _make_sushi(state.rules.recipes.find(ticket.recipe))
		_check(state.served == before + 1, "delivery at %s" % state.elapsed)
		if failures:
			quit(1)
			await process_frame
			return
		if not state.rules.auto_plates and state.phase == State.Phase.RUNNING and state.clean_plates == 0:
			await _sushi_visit(&"returns")
			await _sushi_visit(&"sink", 114)
	while state.phase == State.Phase.RUNNING:
		await process_frame
	print("Solo deliveries ", state.served, " score ", state.score)
	_check(state.stars() == 3 and state.food_burned == 0, "three-star sushi shift")


func _make_sushi(recipe: int) -> void:
	var state := kitchen.state
	var mask := state.rules.recipes[recipe].components
	var roll := (mask & State.Recipe.RICE) != 0
	if roll:
		await _sushi_visit(&"rice")
		await _sushi_visit(&"stove")
	var filling := (
		&"shrimp" if mask == State.Recipe.SHRIMP else (&"cucumber" if mask & State.Recipe.CUCUMBER else &"fish")
	)
	await _sushi_visit(filling)
	await _sushi_visit(&"prep", ceili(state.rules.chop_time * 60) + 6)
	await _use(&"prep", 1, driver)
	await _sushi_visit(&"drain" if state.drained_plates else &"plates")
	if roll:
		await _sushi_visit(&"nori")
		while state.slots[&"stove"].item == State.Item.POT_RAW and state.phase == State.Phase.RUNNING:
			await process_frame
		await _sushi_visit(&"stove")
	await _sushi_visit(&"hatch")


# Walk real kitchen corridors with keyboard input, avoiding both solid
# counters and the idle partner. Stop on a clear tile facing the target.
func _sushi_visit(id: StringName, frames := 1) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i((kitchen.bounds * 2 / 1.18).round()))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var origin := kitchen.bounds - Vector2.ONE * .59
	for obj in kitchen.stations.values():
		grid.set_point_solid(Vector2i(((Vector2(obj.position.x, obj.position.z) + origin) / 1.18).round()))
	if kitchen.co_op:
		var partner := kitchen.cooks[3 - driver].position
		grid.set_point_solid(Vector2i(((Vector2(partner.x, partner.z) + origin) / 1.18).round()))
	var cook := kitchen.cooks[driver]
	var dest := kitchen.stations[id].position
	var cell := Vector2i(((Vector2(dest.x, dest.z) + origin) / 1.18).round())
	var start := Vector2i(((Vector2(cook.position.x, cook.position.z) + origin) / 1.18).round())
	var best: Array[Vector2i] = []
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not grid.is_in_boundsv(cell + d) or grid.is_point_solid(cell + d):
			continue
		var path := grid.get_id_path(start, cell + d)
		if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
			best = path
	if best.is_empty():
		_check(false, "unreachable %s" % id)
		quit(1)
		await process_frame
		return
	for j in range(1, best.size()):
		if j == best.size() - 1 or best[j] - best[j - 1] != best[j + 1] - best[j]:
			await _go(Vector2(best[j]) * 1.18 - origin, driver)
	var target := Vector2(best[-1]) * 1.18 - origin + Vector2(cell - best[-1]) * .24
	await _go(target, driver)
	# At a seam, the last turn can leave us facing the adjacent counter.
	if kitchen.focused.get(driver) != id:
		var face := {Vector2i.UP: "move_forward", Vector2i.DOWN: "move_back",
			Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right"}
		var suffix := "_p2" if driver == 2 and not kitchen.networked else ""
		await _press(StringName(face[cell - best[-1]] + suffix), 5)
	if kitchen.networked:
		await create_timer(.16).timeout
	await _use(id, frames, driver)


func _go(where: Vector2, actor_id: int = 1, x_first: bool = false) -> void:
	for axis in [0, 1] if x_first else [1, 0]:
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
			var stopping := velocity[slot] * absf(velocity[slot]) / 205.0
			Input.action_release(actions[0])
			Input.action_release(actions[1])
			if absf(gap) < 0.060 and absf(velocity[slot]) < 0.65:
				break
			if absf(gap - stopping) > 0.046:
				Input.action_press(actions[0] if gap - stopping < 0.0 else actions[1])
			await process_frame
			if i == 189:
				_check(false, "path to %s blocked at %s" % [where, position])
		Input.action_release(actions[0])
		Input.action_release(actions[1])
		await _frames(2)


func _use(station: StringName, frames: int = 1, actor: int = 1) -> void:
	_check(
		kitchen.focused.get(actor, &"") == station,
		(
			"focus %s (got %s at %s)"
			% [station, kitchen.focused.get(actor, &""), kitchen.cooks[actor].global_position]
		)
	)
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
