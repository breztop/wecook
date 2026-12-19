extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State
var game: Game
var host: bool
var failures := 0
var reports: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	game = load("res://game/game.tscn").instantiate()
	if "--report" in args:
		game.lan.match_log.enabled = true
		game.lan.match_log.uploaded.connect(func(id: String, ok: bool):
			print("REPORT ", id, " ", ok)
			_check(ok and not reports.has(id), "match upload")
			reports.append(id)
		)
	game.lan.relay_test = "--relay" in args
	game.record_path = "user://test_lan1.cfg"
	game.level_02_record_path = "user://test_lan2.cfg"
	root.add_child(game)
	if not host:
		TranslationServer.set_locale("en")
	game.lan.disconnected.connect(func(message): print("DISCONNECT ", message))
	create_timer(26).timeout.connect(func(): push_error("LAN test timed out"); quit(1))
	for level in [0, 1]:
		if not host:
			await create_timer(1.2 if "--online" in args else 0.6).timeout
		game._open_lobby()
		var online := "--online" in args
		game.page.set_online(online)
		if online:
			game.page.address.text = args[level + 1]
			game.page.port.text = "9134" if level == 1 else ""
		else:
			game.page.port.text = args[level + 1]
		if host:
			game.page.level.select(level)
			game.page.host.pressed.emit()
			await game.lan.ready_to_start
			_check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "lobby camera until start")
			_check(game.page.start.visible and not game.kitchen.visible, "ready to launch")
			game.page.start.pressed.emit()
		else:
			if not online:
				game.page.address.text = "127.0.0.1"
			if online and level == 0:
				await game.page.http.request_completed
				var found := false
				for item in game.page.rows.get_children():
					if item is Button and item.text.begins_with(args[1]):
						found = true
						item.pressed.emit()
						break
				_check(found, "Public room visible")
			else:
				game.page.join.pressed.emit()
			await game.lan.started
		print("START ", level)
		_check(game._level_index == level and game.kitchen.networked, "selected level")
		var world := game.kitchen
		_check(root.get_camera_3d() == world.camera, "LAN kitchen camera")
		if "--touch" in args:
			_check(world.follow_actor == (1 if host else 2), "follow local cook")
			_check(world.camera.size < 7, "mobile zoom")
		else:
			_check(world.follow_actor == 0, "desktop overview")
		var state := world.state
		var start := world.cooks[2].position
		if not host:
			Input.action_press("move_back" if level else "move_right")
			await create_timer(0.21).timeout
			Input.action_release("move_back" if level else "move_right")
			if level:
				Input.action_press("move_left")
				await create_timer(0.28).timeout
				Input.action_release("move_left")
				Input.action_press("move_back")
				await create_timer(0.12).timeout
				Input.action_release("move_back")
			await create_timer(0.3).timeout
			print("P2 ", world.cooks[2].position, " target ", world.focused)
			for expected in [State.Item.PLATE, State.Item.EMPTY, State.Item.PLATE]:
				_use(true)
				await create_timer(0.08).timeout
				_use(false)
				var deadline := Time.get_ticks_msec() + 650
				while state.held_item(2) != expected and Time.get_ticks_msec() < deadline and not world.shift_paused:
					await process_frame
				_check(state.held_item(2) == expected, "guest plate exchange")
				await create_timer(0.06).timeout
		else:
			Input.action_press("move_left")
			await create_timer(0.15).timeout
			Input.action_release("move_left")
			await create_timer(3.0).timeout
			_check(not game.lan.replica.holds.has(2), "guest released station")
			game.hud.top.get_node("Pause").pressed.emit()
		if not host and not world.shift_paused:
			await game.lan.paused_changed
		print("PAUSED ", state.elapsed, " ", world.cooks[2].position, " ", state.hands)
		_check(world.cooks[1].position.x < world.spawns[1].position.x - 0.2, "P1 movement")
		_check(world.cooks[2].position.distance_to(start) > 0.3, "movement")
		_check(world.shift_paused and state.held_item(2) == State.Item.PLATE and state.clean_plates == 1, "plate")
		var frozen := state.elapsed
		await create_timer(0.18).timeout
		_check(state.elapsed == frozen, "pause")
		if host:
			await create_timer(0.4).timeout
			game._resume()
			await create_timer(0.35).timeout
			game._restart()
		else:
			await game.lan.started
		_check(state.clean_plates == 2 and state.held_item(2) == State.Item.EMPTY, "restart")
		if host:
			state.hands[2] = State.Item.PEPPER
			await create_timer(2.2).timeout
		else:
			await create_timer(0.38).timeout
			Input.action_press("throw_food")
			await create_timer(0.13).timeout
			Input.action_release("throw_food")
			await create_timer(0.25).timeout
			Input.action_press("dash")
			await create_timer(0.1).timeout
			Input.action_release("dash")
			await create_timer(0.87).timeout
		_check(world.flight.food.parcels.size() == 1 and state.held_item(2) == State.Item.EMPTY, "LAN throw")
		_check(world.cooks[2].position.z > start.z + 0.85, "LAN dash")
		if "--report" in args and not host:
			_use(true)
			await create_timer(0.08).timeout
			_use(false)
		if host:
			state.hands[1] = State.Item.PLATED_PEPPER
			state.interact(1, &"hatch")
			state.advance(state.rules.duration, {})
			world._on_shift_finished()
		else:
			await game.lan.finished
		_check(state.phase == State.Phase.FINISHED and state.served == 1, "result")
		_check(game.records.score(true, true) == state.score and game.records.score(true) == 0, "LAN record")
		print("RESULT ", state.score, " ", state.missed, " ", game.lan.net.connection_info(game.lan.guest if host else 1))
		if host == (level == 0):
			await create_timer(0.65).timeout
			game._show_home()
		else:
			await game.lan.disconnected
			_check(game.kitchen == null and game.page is Game.Lobby, "disconnect")
		await create_timer(0.2).timeout
	if "--report" in args:
		var until := Time.get_ticks_msec() + 3000
		while reports.size() < 2 and Time.get_ticks_msec() < until:
			await process_frame
		_check(reports.size() == 2, "one report per finished round")
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


func _use(down: bool) -> void:
	if is_instance_valid(game.touch):
		var event := InputEventScreenTouch.new()
		event.index = 1
		event.position = game.touch.buttons[&"use_station"]
		event.pressed = down
		root.push_input(event, true)
	elif down:
		Input.action_press("use_station")
	else:
		Input.action_release("use_station")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
