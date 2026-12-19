extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://game/game.tscn").instantiate()
	root.add_child(game)
	assert(tr("Play") == "开始游戏")
	assert(game.page.get_node("Briefing/Play").get_theme_font("font").has_char("开".unicode_at(0)))
	for action in ["About", "Settings"]:
		game.page.get_node("Briefing/" + action).pressed.emit()
		await process_frame
		if action == "Settings":
			game.page._toggle()
			game.page.box.get_node("Language").item_selected.emit(1)
			assert(tr("Play") == "Play")
			game.page.box.get_node("Language").item_selected.emit(0)
			assert(tr("Use") == "交互")
			game.page.field.text = "8.163.2.89:443"
			assert(game.page._address() == "https://8.163.2.89:443")
			game.page.field.text = "http://8.163.2.89"
			assert(game.page._address() == "")
			await process_frame
			print("Settings size ", game.page.box.size)
		game.page.back.emit()
	game._start_shift(false)
	await process_frame
	assert(game.touch.stick.joystick_mode == VirtualJoystick.JOYSTICK_FOLLOWING)
	var camera: Camera3D = game.kitchen.camera
	assert(game.kitchen.follow_actor == 1 and camera.size < 7)
	var initial := camera.position
	var stick := InputEventScreenTouch.new()
	stick.index = 0
	stick.pressed = true
	stick.position = Vector2(220, 510)
	root.push_input(stick, true)
	assert(not Input.is_action_pressed("move_right"))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(360, 510)
	root.push_input(drag, true)
	var use := InputEventScreenTouch.new()
	use.index = 1
	use.pressed = true
	use.position = Vector2(1144, 560)
	root.push_input(use, true)
	assert(Input.is_action_pressed("move_right") and Input.is_action_pressed("use_station"))
	for frame in 12:
		await physics_frame
	assert(camera.position.x > initial.x)
	drag.position = Vector2(290, 435)
	root.push_input(drag, true)
	assert(Input.is_action_pressed("move_forward") and Input.is_action_pressed("use_station"))
	assert(not Input.is_action_pressed("move_right"))
	game._pause()
	assert(not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("use_station"))
	game._resume()
	game._restart()
	assert(camera.position.is_equal_approx(initial))
	for corner in [Vector3(-6.6, 0, -3.6), Vector3(6.6, 0, 3.6)]:
		game.kitchen.cooks[1].position = corner
		game.kitchen.set_view(1)
		var screen := camera.unproject_position(corner)
		print("Corner ", screen)
		assert(Rect2(405, 140, 535, 470).has_point(screen))
	game._start_shift(true)
	assert(game.kitchen.follow_actor == 0 and is_equal_approx(camera.size, 9.55))
	print("Mobile flow OK")
	quit()
