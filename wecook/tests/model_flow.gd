extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State

var game: Game
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_model_first.cfg"
	game.level_02_record_path = "user://test_model_second.cfg"
	root.add_child(game)
	await process_frame
	var route := game.page.get_node("Route")
	_check(root.get_camera_3d() == route.camera, "map camera is active")
	_check(route.wheels.size() == 4, "assembled van")
	_check(game.page.details.get_rect().end.y <= game.page.record.position.y, "briefing fits")
	await _capture("map")
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_RIGHT
	arrow.pressed = true
	Input.parse_input_event(arrow)
	await create_timer(0.9).timeout
	arrow.pressed = false
	Input.parse_input_event(arrow)
	_check(game._level_index == 1 and route.van.position.x > 2.0, "drive to relay shift")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.position = Vector2(610, 310)
	click.button_index = MOUSE_BUTTON_LEFT
	game.page._unhandled_input(click)
	_check(game._level_index == 0, "select first district")
	for i in 2:
		game._select_level(i)
		game._start_shift(true)
		await process_frame
		var kitchen := game.kitchen
		_check(kitchen.camera == root.get_camera_3d(), "game camera active")
		_check(kitchen.get_node("World/Structure").market == (i == 1), "level theme")
		_check(kitchen.cooks[1].model.scene_file_path != kitchen.cooks[2].model.scene_file_path, "distinct chefs")
		for station in kitchen.stations.values():
			var props: Array[Node] = station.get_node("Visual").get_children()
			_check(not props.is_empty() and props[0].scene_file_path.ends_with(".glb"), station.station_label)
			var point := kitchen.camera.unproject_position(station.title.global_position)
			_check(Rect2(40, 96, 916, 512).has_point(point), "visible station " + str(point))
		await _capture("kitchen_%02d" % (i + 1))
		var hand := kitchen.cooks[1].hand_view
		for item in State.Item.values():
			hand.show_item(item)
			var count := 0 if item == State.Item.EMPTY else (3 if item == State.Item.PLATED_DUO else (2 if item in State.PLATED else 1))
			_check(hand.get_child_count() == count, "model parts for " + State.ITEM_NAMES[item])
			for part in hand.get_children():
				_check(part.scene_file_path.ends_with(".glb"), "imported prop")
		hand.show_item(State.Item.EMPTY)
		var head := kitchen.cooks[1].model.get_node("Head")
		Input.action_press("move_left")
		await create_timer(0.2).timeout
		Input.action_release("move_left")
		_check(head.rotation.x > 0.075, "moving chef")
		game._pause()
		var pose: Transform3D = head.global_transform
		await create_timer(0.1).timeout
		_check(head.global_transform.is_equal_approx(pose), "paused pose")
		game._show_home()
		await process_frame
	print("model checks: %d failures" % errors)
	quit(int(errors != 0))


func _capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var target := ProjectSettings.globalize_path("res://../build/" + label + ".png")
	_check(frame.save_png(target) == OK, "save " + target)


func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		errors += 1
