extends "res://tests/level_02_flow.gd"

var host: bool
var reports: Array[String] = []


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var full := "--lead" in args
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
	game.campaign_path = ""
	root.add_child(game)
	if not host:
		TranslationServer.set_locale("en")
	game.lan.disconnected.connect(func(message): print("DISCONNECT ", message))
	var watchdog := Timer.new()
	watchdog.one_shot = true
	root.add_child(watchdog)
	watchdog.timeout.connect(func(): push_error("LAN level timed out"); quit(1))
	var rounds := [1] if "--second-only" in args else [0, 1]
	for level in rounds:
		var selected: int = 9 if level == 0 and "--finale" in args else level
		watchdog.start(50 if level == 0 and "--cook" in args else 31)
		if not host:
			await create_timer(2.5 if "--online" in args else 0.6).timeout
		game._open_lobby()
		var online := "--online" in args
		game.page.set_online(online)
		if online:
			game.page.address.text = args[level + 1]
			game.page.port.text = "9134" if level == 1 else ""
		else:
			game.page.port.text = args[level + 1]
		if host:
			game.campaign.stars.fill(3)
			game.campaign.gates = 15 if selected else 0
			game.campaign.last = selected
			game.page.host.pressed.emit()
			print("HOST ", game.page.status.text, " ", game.page.server)
			await game.lan.map_entered
			await _frames(6)
			_check(game.page.selected == selected and game.kitchen == null, "host world map")
			if not selected:
				game.page.route.target = game.page.Layout.pad(0)
				await create_timer(1.6).timeout
				game.page.park(0)
				await create_timer(0.4).timeout
			game.page.get_node("Briefing/CoOp").pressed.emit()
			await game.lan.started
		else:
			if not online:
				game.page.address.text = "127.0.0.1"
			if online and level == 0:
				var found := false
				for attempt in 5:
					await game.page.http.request_completed
					for item in game.page.rows.get_children():
						if item is Button and item.text.begins_with(args[1]):
							found = true
							item.pressed.emit()
							break
					if found:
						break
					await create_timer(0.6).timeout
					game.page._refresh_rooms()
				if not found:
					push_error("Public room not found")
					quit(1)
					return
			else:
				game.page.join.pressed.emit()
			await game.lan.map_entered
			_check(game.page.guest and game.page.get_node("Briefing/CoOp").disabled, "guest observes")
			if not selected:
				await create_timer(0.8).timeout
				_check(game.page.progress.gates == 1 and game.campaign.gates == 0, "host switch only")
				_check(game.page.selected == -1, "guest sees car leave flag")
			await game.lan.started
		print("START ", selected + 1)
		_check(game._level_index == selected and game.kitchen.networked, "selected level")
		var world := game.kitchen
		_check(root.get_camera_3d() == world.camera, "LAN kitchen camera")
		if "--touch" in args:
			_check(world.follow_actor == (1 if host else 2), "follow local cook")
			_check(world.camera.size < 7, "mobile zoom")
		else:
			_check(world.follow_actor == 0, "desktop overview")
		var state := world.state
		if full:
			watchdog.start(state.rules.duration + 15)
			kitchen = world
			driver = 1 if host else 2
			if args[args.find("--lead") + 1] == args[0]:
				await _play_shift(level)
			elif host:
				await kitchen.shift_finished
			else:
				await game.lan.finished
			print("CLEARED ", level + 1, " stars=", state.stars(), " served=", state.served, " washed=", state.plates_washed)
			_check(state.stars() == 3 and state.served == state.rules.order_schedule.size(), "complete shift")
			_check(state.plates_washed == state.served - 1 and state.missed == 0 and state.food_burned == 0, "clean service")
			_check(state.score == (1050 if level == 0 else 890), "perfect score")
			_check(game.page.scene_file_path == "res://ui/shift_result.tscn", "shift result page")
		else:
			await _quick_test(args, level, selected)
		_check(game.records.score(true, true) == state.score and game.records.score(true) == 0, "LAN record")
		print("RESULT ", state.score, " ", state.missed, " ", game.lan.net.connection_info(game.lan.guest if host else 1))
		if host:
			await create_timer(0.3).timeout
			game.page.get_node("Dialog/Secondary").pressed.emit()
		else:
			await game.lan.map_entered
		_check(game.lan.active and game.kitchen == null and game.page.selected == selected, "return to shared map")
		if level == 0 and not full and not "--report" in args:
			if host:
				game.page.park(1)
				await create_timer(0.45).timeout
				game.page.get_node("Briefing/CoOp").pressed.emit()
			await game.lan.started
			_check(game._level_index == 1 and game.kitchen.networked, "second kitchen in same room")
		if host == (level == 0):
			await create_timer(2.0 if full else 0.65).timeout
			game._show_home()
		else:
			await game.lan.disconnected
			_check(game.kitchen == null and game.page is Game.Lobby, "disconnect")
		await create_timer(0.2).timeout
	if "--report" in args:
		var until := Time.get_ticks_msec() + 8500
		while reports.size() < rounds.size() and Time.get_ticks_msec() < until:
			await process_frame
		_check(reports.size() == rounds.size(), "one report per finished round")
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


# Position P2 on the host to isolate the real guest input and replication
# path from route timing. All kitchen changes come from ordinary Use events.
func _prepare_roast() -> void:
	var state := game.kitchen.state
	await _work_at(Vector2(-4.23, -1.40), &"pepper", func(): return state.held_item(2) == State.Item.PEPPER)
	await _work_at(Vector2(-2.92, -1.10), &"prep", func(): return state.slots[&"prep"].item == State.Item.CUT_PEPPER)
	await _work_at(Vector2(-2.92, -1.10), &"prep", func(): return state.held_item(2) == State.Item.CUT_PEPPER)
	await _work_at(Vector2(0, -1.10), &"stove", func(): return state.slots[&"stove"].item == State.Item.CUT_PEPPER)
	await _work_at(Vector2(2.45, -0.84), &"plates", func(): return state.held_item(2) == State.Item.PLATE)
	while state.slots[&"stove"].item == State.Item.CUT_PEPPER:
		await process_frame
	await _work_at(Vector2(0, -1.10), &"stove", func(): return state.held_item(2) == State.Item.PLATED_PEPPER)
	await _work_at(Vector2(4.82, -0.84), &"hatch", func(): return state.served == 1)
	await _work_at(Vector2(3.83, 1.64), &"sink", func(): return state.plates_washed == 1)
	_check(state.served == 1 and state.clean_plates == 2, "guest completed dish and wash")
	print("Guest roast OK")


func _work_at(pos: Vector2, station: StringName, done: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	if host:
		game.lan.players[1].pos = pos
	else:
		while game.kitchen.focused.get(2) != station and Time.get_ticks_msec() < deadline:
			await process_frame
		await create_timer(0.16).timeout
		_press_station(true)
	while not done.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	if not host:
		_press_station(false)
	if not done.call():
		push_error("Guest interaction failed at %s, focus %s, hand %s" % [station, game.kitchen.focused, game.kitchen.state.hands])
		quit(1)
		await process_frame
	await create_timer(0.20).timeout


func _press_station(down: bool) -> void:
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


func _play_shift(level: int) -> void:
	var state := kitchen.state
	await create_timer(0.35).timeout
	for ticket in state.rules.order_schedule:
		while state.elapsed < ticket.x and state.phase == State.Phase.RUNNING:
			await process_frame
		if state.phase == State.Phase.FINISHED:
			break
		var count := state.served
		if level == 0:
			await _cook_and_serve(ticket.y)
		else:
			await _dish(ticket.y)
		print("SERVICE ", state.served, " at ", state.elapsed, " score ", state.score)
		_check(state.served == count + 1, "service")
		if failures:
			quit(1)
			await process_frame
			return
		if state.phase == State.Phase.RUNNING:
			if level == 0:
				await _wash()
			else:
				await _wash_relay()
	if state.phase == State.Phase.RUNNING:
		if host:
			await kitchen.shift_finished
		else:
			await game.lan.finished


func _use(station: StringName, frames: int = 1, _actor: int = 1) -> void:
	var state := kitchen.state
	var before := state.held_item(driver)
	_check(kitchen.focused.get(driver) == station, "expected %s, focus %s" % [station, kitchen.focused])
	_press_station(true)
	await create_timer(maxf(0.09, frames / 60.0 + 0.08)).timeout
	_press_station(false)
	# Immediately tap again after chopping, even within the same physics tick.
	var deadline := Time.get_ticks_msec() + 1000
	while state.phase == State.Phase.RUNNING and Time.get_ticks_msec() < deadline:
		if state.held_item(driver) != before or (station == &"sink" and not state.dirty_plates):
			return
		await process_frame
	if state.phase == State.Phase.RUNNING:
		_check(false, "no change at %s hand %s error %s" % [station, before, game.lan.action_error()])


func _quick_test(args: PackedStringArray, level: int, selected: int) -> void:
	var world := game.kitchen
	var state := world.state
	if level == 0 and "--cook" in args:
		await _prepare_roast()
		if host:
			await create_timer(0.5).timeout
			game._restart()
		else:
			await game.lan.started
	if selected == 9:
		await _work_at(Vector2(5.55, 1.50), &"plates", func(): return state.held_item(2) == State.Item.PLATE)
		if host:
			await create_timer(0.5).timeout
	else:
		var start := world.cooks[2].position
		if not host:
			game.hud.top.get_node("Pause").pressed.emit()
			_check(game.exit_prompt.visible and game.lan.active, "confirm before disconnect")
			game.exit_prompt.hide()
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
				_press_station(true)
				await create_timer(0.08).timeout
				_press_station(false)
				var deadline := Time.get_ticks_msec() + 2000
				while state.held_item(2) != expected and Time.get_ticks_msec() < deadline and not world.shift_paused:
					await process_frame
				_check(state.held_item(2) == expected, "guest plate exchange expected=%d rev=%d reason=%s" % [
					expected, game.lan.replica.revisions[&"plates"], game.lan.action_error()])
				await create_timer(0.06).timeout
		else:
			Input.action_press("move_left")
			await create_timer(0.15).timeout
			Input.action_release("move_left")
			# Let the guest observe all three transitions before pausing, even
			# when ordered delivery waits for a missing release packet.
			var deadline := Time.get_ticks_msec() + 8000
			while (game.lan.replica.revisions[&"plates"] < 3 or game.lan.replica.holds.has(2)) and Time.get_ticks_msec() < deadline:
				await process_frame
			_check(game.lan.replica.revisions[&"plates"] == 3, "exactly three plate interactions")
			await create_timer(0.35).timeout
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
		_press_station(true)
		await create_timer(0.08).timeout
		_press_station(false)
	if host:
		state.hands[1] = State.Item.PLATED_PEPPER
		state.interact(1, &"hatch")
		state.advance(state.rules.duration, {})
		world._on_shift_finished()
	else:
		await game.lan.finished
	_check(state.phase == State.Phase.FINISHED and state.served == 1, "result")
