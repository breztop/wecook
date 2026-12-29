extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	assert(tr("Play") == "开始游戏")
	assert(game.page.get_node("Briefing/Play").get_theme_font("font").has_char("开".unicode_at(0)))
	for action in ["About", "Settings"]:
		game.page.get_node("Briefing/" + action).pressed.emit()
		await process_frame
		if action == "Settings":
			for caption in "通用声音画质网络测试":
				assert(preload("res://assets/ui/fonts/Chinese.otf").has_char(caption.unicode_at(0)))
			game.page.tabs.get_node("TestFeatures").pressed.emit()
			await process_frame
			assert(game.page.tests.is_visible_in_tree())
			var monitor = game.page.tests.get_node("PerformanceMonitor")
			assert(not monitor.button_pressed)
			monitor.button_pressed = true
			assert(game.page.performance_monitor)
			monitor.button_pressed = false
			assert(game.page.tests.size.x <= 520 and game.page.tests.size.y <= 552)
			var unlock = game.page.tests.get_node("AllLevels")
			unlock.button_pressed = true
			game._apply_options(game.page)
			assert(game.campaign.all_levels)
			unlock.button_pressed = false
			game._apply_options(game.page)
			assert(game.campaign == game.regular_campaign)
			game.page.general.get_node("Language").item_selected.emit(1)
			assert(tr("Play") == "Play")
			game.page.general.get_node("Language").item_selected.emit(0)
			assert(tr("Use") == "交互")
			game.page.tabs.get_node("GraphicsTab").pressed.emit()
			assert(game.page.graphics.visible)
			var full_screen = game.page.graphics.get_node("Fullscreen")
			full_screen.button_pressed = false
			game._apply_options(game.page)
			assert(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP)
			full_screen.button_pressed = true
			game._apply_options(game.page)
			assert(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND)
			var slider: HSlider = game.page.graphics.get_node("ViewRow/View")
			slider.value = 1.2
			assert(is_equal_approx(game.page.zoom, 1.2) and is_equal_approx(game.page.zoom_local, 1.2))
			game.page.general.get_node("Sensitivity").item_selected.emit(0)
			assert(game.page.sensitivity == 0)
			game.page.tabs.get_node("SoundTab").pressed.emit()
			assert(game.page.sound_page.visible)
			game.page.tabs.get_node("NetworkTab").pressed.emit()
			assert(game.page.network.visible)
			game.page.field.text = "8.163.2.89:443"
			assert(game.page._address() == "https://8.163.2.89:443")
			game.page.field.text = "http://8.163.2.89"
			assert(game.page._address() == "")
			await process_frame
			print("Settings size ", game.page.box.size)
		game.page.back.emit()
	var original = game.regular_campaign.data()
	game._options(false)
	game.page.all_levels = true
	game._apply_options(game.page)
	game._show_map()
	var picker = game.page.get_node("LevelPicker")
	assert(picker.item_count == preload("res://levels/catalog.gd").NAMES.size())
	for i in 10:
		picker.item_selected.emit(i)
		assert(game.page.selected == i and not game.page.get_node("Briefing/CoOp").disabled)
	game.page.get_node("Briefing/CoOp").pressed.emit()
	assert(game._level_index == 9 and game.kitchen.co_op)
	game._show_home()
	game._options(false)
	game.page.all_levels = false
	game._apply_options(game.page)
	assert(game.campaign.data() == original and not game.campaign.available(9))
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	game._show_map()
	var map = game.page
	var start: Vector3 = map.route.target
	var finger := InputEventScreenTouch.new()
	finger.index = 0
	finger.position = Vector2(180,510)
	finger.pressed = true
	root.push_input(finger,true)
	var steer := InputEventScreenDrag.new()
	steer.index = 0
	steer.position = Vector2(320,510)
	root.push_input(steer,true)
	for frame in 15:
		await physics_frame
	assert(map.route.target.x > start.x + 0.3)
	finger.pressed = false
	root.push_input(finger,true)
	game._show_home()
	assert(not Input.is_action_pressed("move_right"))
	game._start_shift(false)
	await process_frame
	assert(game.touch.stick.joystick_mode == VirtualJoystick.JOYSTICK_FOLLOWING)
	var camera: Camera3D = game.kitchen.camera
	assert(game.kitchen.follow_actor == 1 and game.kitchen._solo_camera_follow)
	game._pause()
	var view: HSlider = game.page.get_node("Dialog/View")
	view.value = 1.1
	var narrow := camera.fov
	view.value = 1.2
	assert(game.page.get_node("Dialog/ViewLabel").text.ends_with("40%") and camera.fov > narrow)
	var middle := camera.fov
	view.value = 1.3
	assert(camera.fov > middle)
	view.value = 3.0
	var overview := camera.fov
	game._resume()
	game.kitchen.set_zoom(1.2)
	assert(camera.fov<overview)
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
	assert(camera.fov==overview)
	game.kitchen.set_zoom(1.2)
	for corner in [Vector3(-6.6, 0, -3.6), Vector3(6.6, 0, 3.6)]:
		game.kitchen.cooks[1].position = corner
		game.kitchen._fit_view()
		var screen := camera.unproject_position(corner)
		print("Corner ", screen)
		assert(Rect2(405, 140, 535, 470).has_point(screen))
	game._restart()
	var state = game.kitchen.state
	state.hands[1] = game.Kitchen.State.Item.FISH
	var aim := InputEventScreenTouch.new()
	aim.pressed = true
	aim.index = 2
	aim.position = game.touch.buttons[&"throw_food"]
	root.push_input(aim, true)
	await physics_frame
	assert(Input.is_action_pressed("throw_food"))
	drag.index = 2
	drag.position = Vector2(870, 310)
	root.push_input(drag, true)
	await physics_frame
	await physics_frame
	assert(not Input.is_action_pressed("throw_food"))
	assert(state.held_item(1) == game.Kitchen.State.Item.FISH)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(game.kitchen.shift_paused)
	game._resume()
	game._confirm_leave()
	assert(game.exit_prompt.visible)
	assert(game.touch.verb != "")
	game.exit_prompt.hide()
	for i in 20:
		game._restart()
		await physics_frame
		assert(game.kitchen.state.held_item(1) == 0 and not game.kitchen.shift_paused)
		assert(game.touch.fingers.is_empty())
	game._start_shift(true)
	assert(game.kitchen.follow_actor == 0 and is_equal_approx(camera.fov, overview))
	print("Mobile flow OK")
	quit()
