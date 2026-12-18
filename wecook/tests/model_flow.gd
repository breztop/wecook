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
	_check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "home stage")
	_check_controls(game.page)
	await _capture("home")
	_click(game.page.get_node("Briefing/Multiplayer").get_global_rect().get_center())
	await process_frame
	_check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "lobby stage")
	_check_controls(game.page)
	await _capture("lobby")
	_click(game.page.get_node("Back").get_global_rect().get_center())
	_click(game.page.get_node("Briefing/Play").get_global_rect().get_center())
	await process_frame
	var route := game.page.get_node("Route")
	_check(root.get_camera_3d() == route.camera, "map camera is active")
	_check(route.wheels.size() == 4, "assembled van")
	_check(game.page.details.get_rect().end.y <= game.page.record.position.y, "briefing fits")
	_check_controls(game.page)
	await _capture("map")
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_RIGHT
	arrow.pressed = true
	Input.parse_input_event(arrow)
	await create_timer(0.9).timeout
	arrow.pressed = false
	Input.parse_input_event(arrow)
	_check(game._level_index == 1 and route.van.position.x > 2.0, "drive to relay shift")
	_click(Vector2(352, 310))
	_check(game._level_index == 0, "select first district")
	for i in 2:
		if i == 1:
			_click(game.page.get_node("Briefing/Play").get_global_rect().get_center())
		game._select_level(i)
		_click(game.page.get_node("Briefing/CoOp").get_global_rect().get_center())
		await process_frame
		var kitchen := game.kitchen
		_check(kitchen.camera == root.get_camera_3d(), "game camera active")
		_check(kitchen.get_node("World/Structure").market == (i == 1), "level theme")
		_check(kitchen.cooks[1].model.scene_file_path != kitchen.cooks[2].model.scene_file_path, "distinct chefs")
		for station in kitchen.stations.values():
			var props: Array[Node] = station.get_node("Visual").get_children()
			_check(not props.is_empty() and props[0].scene_file_path.ends_with(".glb"), station.station_label)
			var point := kitchen.camera.unproject_position(station.title.global_position)
			_check(Rect2(40, 110, 1200, 516).has_point(point), "visible station " + str(point))
		_check_controls(game.hud)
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
		var idle_angle: float = head.rotation.x
		Input.action_press("move_left")
		await create_timer(0.2).timeout
		Input.action_release("move_left")
		_check(head.rotation.x > idle_angle + 0.075, "moving chef")
		_click(game.hud.top.get_node("Pause").get_global_rect().get_center())
		_check(kitchen.shift_paused, "pause button")
		_check_controls(game.page)
		var pose: Transform3D = head.global_transform
		await create_timer(0.1).timeout
		_check(head.global_transform.is_equal_approx(pose), "paused pose")
		_click(game.page.get_node("Dialog/Leave").get_global_rect().get_center())
		await process_frame
	print("model checks: %d failures" % errors)
	quit(int(errors != 0))


func _click(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _check_controls(page: Control) -> void:
	for node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		var bounds := control.get_global_rect()
		_check(Rect2(-1, -1, 1282, 722).encloses(bounds), "%s outside screen %s" % [node.get_path(), bounds])
		if node is Label and node.get_parent() is Panel:
			_check(node.get_parent().get_global_rect().grow(1).encloses(bounds),
					"%s outside panel %s" % [node.get_path(), bounds])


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
