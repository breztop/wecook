extends "res://tests/level_02_flow.gd"

var host: bool
var reports: Array[String] = []


# Exercise the same collection and settlement as a normal game, entirely
# in memory. Only the explicit --report path below may send a report.
class LocalMatchLog extends "res://network/match_log.gd":
	func finish(_server: String, state: State) -> void:
		var report := _take_report(state)
		if report.role == "guest":
			var summary: Dictionary = report.events[-2 if report.mode == "online" else -1]
			assert(summary.result == "correction_stats" and summary.seq > 0)
		if report.mode == "online":
			assert(report.events[-1].result.begins_with("route_"))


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
	else:
		game.lan.match_log.free()
		game.lan.match_log = LocalMatchLog.new()
		game.lan.match_log.enabled = true
	game.lan.relay_test = "--relay" in args
	game.record_path = "user://test_lan1.cfg"
	game.level_02_record_path = "user://test_lan2.cfg"
	game.campaign_path = ""
	root.add_child(game)
	if "--stall" in args and not host:
		# Block once before READY, just like synchronous kitchen loading.
		game.lan.prepared.connect(func(_level: int): OS.delay_msec(1650), CONNECT_ONE_SHOT)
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
		var online := "--online" in args
		game._open_lobby("", false, online)
		game.page.set_online(online)
		if online:
			game.page.address.text = args[level + 1]
			game.page.port.text = "9134" if level == 1 else ""
		else:
			game.page.port.text = args[level + 1]
		if host:
			game.campaign.all_levels = selected == 9
			game.campaign.stars.fill(0 if selected == 9 else 3)
			game.campaign.gates = 15 if selected else 0
			game.campaign.last = selected
			game.page.host.pressed.emit()
			print("HOST ", game.page.status.text, " ", game.page.server)
			await game.lan.map_entered
			await _frames(6)
			_check(game.page.selected == preload("res://levels/world_order.gd").stop_for_id(selected) and game.kitchen == null, "host world map")
			if not selected:
				game.page.route.target = game.page.Layout.pad(0)
				# Keep driving long enough for a retransmitted gate event to
				# reach the guest before parking changes its selection.
				await create_timer(2.5).timeout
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
			if selected == 9:
				_check(game.page.progress.all_levels and game.page.progress.total() == 0, "host test mode")
				_check(not game.page.has_node("LevelPicker"), "only host can pick")
			_check(game.page.guest and game.page.get_node("Briefing/CoOp").disabled, "guest observes")
			if not selected:
				# A reliable gate retransmission can arrive after the car parks.
				# Check both events independently before leaving the map.
				var progress := (game.page as Game.MapPage).progress
				var left_flag := false
				var deadline := Time.get_ticks_msec() + 5000
				while game.lan.on_map and game.page is Game.MapPage and Time.get_ticks_msec() < deadline:
					left_flag = left_flag or game.page.selected == -1
					if left_flag and progress.gates == 1:
						break
					await process_frame
				_check(progress.gates == 1 and game.campaign.gates == 0, "host switch only")
				_check(left_flag, "guest sees car leave flag")
			await game.lan.started
		print("START ", selected + 1)
		_check(game._level_index == selected and game.kitchen.networked, "selected level")
		var world := game.kitchen
		_check(root.get_camera_3d() == world.camera, "LAN kitchen camera")
		_check(world.follow_actor == (1 if host else 2), "follow local cook")
		_check(world.camera.fov < world._overview_fov, "local zoom")
		var state := world.state
		if "--stall" in args:
			await _check_stall_recovery(level)
		if full:
			watchdog.start(state.rules.duration + 15)
			kitchen = world
			driver = 1 if host else 2
			if args[args.find("--lead") + 1] == args[0]:
				await _play_shift()
			elif host:
				await kitchen.shift_finished
			else:
				await game.lan.finished
			print("CLEARED ", level + 1, " stars=", state.stars(), " served=", state.served, " washed=", state.plates_washed)
			_check(state.stars() == 3 and state.served >= state.rules.minimum_deliveries, "three-star shift")
			_check(state.plates_washed == 0 and state.food_burned == 0, "clean service")
			_check(state.score >= state.rules.star_scores.z, "three-star score")
			_check(game.page.scene_file_path == "res://ui/shift_result.tscn", "shift result page")
		else:
			await _quick_test(args, level, selected)
		_check(game.records.score(true, true) == (0 if selected == 9 else state.score) and game.records.score(true) == 0, "LAN record")
		print("RESULT ", state.score, " ", state.missed, " ", game.lan.net.connection_info(game.lan.guest if host else 1))
		if host:
			await create_timer(0.3).timeout
			game.page.get_node("Dialog/Secondary").pressed.emit()
		else:
			await game.lan.map_entered
		_check(game.lan.active and game.kitchen == null and game.page.selected == preload("res://levels/world_order.gd").stop_for_id(selected), "return to shared map")
		if level == 0 and not full and not "--report" in args:
			if host:
				game.page.park(1)
				await create_timer(0.45).timeout
				game.page.get_node("Briefing/CoOp").pressed.emit()
			await game.lan.started
			_check(game._level_index == 1 and game.kitchen.networked, "second kitchen in same room")
			if not host:
				game._laugh(2)
			var cue := Game.Kitchen.Cue.COUNT + Game.Kitchen.Cue.LAUGH
			var cue_deadline := Time.get_ticks_msec() + 2500
			while game.kitchen.cues[cue] == 0 and Time.get_ticks_msec() < cue_deadline:
				await process_frame
			await create_timer(0.2).timeout
			_check(game.kitchen.cues[cue] == 1, "guest emote once")
			if host:
				await create_timer(0.65).timeout
				game._room_settings()
				game._return_to_map()
			else:
				await game.lan.map_entered
			_check(game.lan.active and game.page is Game.MapPage, "abandon to map together")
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


func _check_stall_recovery(level: int) -> void:
	var session: NLSession = game.lan.net.session
	if host and not level:
		var stats := game.lan.match_log.performance
		print("LOADING skew=", stats.start_skew, " wait=", stats.input_wait)
		_check(stats.start_skew < -32 and stats.input_wait < 1500, "recover loading skew before start")
	await create_timer(0.5).timeout
	var stall_host := level == 1
	var start := Time.get_ticks_msec()
	if host == stall_host:
		OS.delay_msec(850)
	if not host:
		# Keep the guest idle until the host has checked fresh input, then
		# exercise movement, station presses, dash and throw as usual.
		while Time.get_ticks_msec() - start < 2500:
			await process_frame
		return
	var last := session.input_sync.latest_tick_for(game.lan.guest)
	var stable := 0
	var skew := 0
	while Time.get_ticks_msec() - start < 2350:
		await physics_frame
		var latest := session.input_sync.latest_tick_for(game.lan.guest)
		if latest == last:
			continue
		last = latest
		skew = latest - session.clock.tick
		if Time.get_ticks_msec() - start >= 850:
			stable = stable + 1 if absi(skew) <= NLClock.JUMP_TICKS else 0
			if stable >= 4:
				break
	print("RECOVERY stall_host=", stall_host, " elapsed_after_stall=", Time.get_ticks_msec() - start - 850,
		" skew=", skew, " rejected=", game.lan._inputs.rejected, " max_skew=", game.lan._inputs.max_skew)
	_check(stable >= 4, "four new inputs in sync after a long frame")
	# Start the next interaction test on the same schedule as the guest.
	while Time.get_ticks_msec() - start < 2500:
		await process_frame


# Position P2 on the host to isolate the real guest input and replication
# path from route timing. All kitchen changes come from ordinary Use events.
func _prepare_sashimi() -> void:
	var state := game.kitchen.state
	await _work_at(Vector2(-6.1, -0.59), &"fish", func(): return state.held_item(2) == State.Item.FISH)
	await _work_at(Vector2(-5.9, 3.14), &"prep", func(): return state.slots[&"prep"].item == State.Item.CUT_FISH)
	await _work_at(Vector2(-5.9, 3.14), &"prep", func(): return state.held_item(2) == State.Item.CUT_FISH)
	await _work_at(Vector2(6.1, -0.59), &"plates", func(): return state.held_item(2) == State.Item.FISH_PLATE)
	await _work_at(Vector2(6.1, -2.95), &"hatch", func(): return state.served == 1)
	_check(state.served == 1 and state.clean_plates == 2, "guest completed sashimi")
	print("Guest sashimi OK")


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


func _play_shift() -> void:
	var state := kitchen.state
	await create_timer(0.35).timeout
	while state.phase == State.Phase.RUNNING and state.rules.duration - state.elapsed > 25:
		var count := state.served
		var ticket = state.orders.back()
		await _make_sushi(state.rules.recipes.find(ticket.recipe))
		print("SERVICE ", state.served, " at ", state.elapsed, " score ", state.score)
		_check(state.served == count + 1, "service")
		if failures:
			quit(1)
			await process_frame
			return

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
		await _prepare_sashimi()
		if host:
			await create_timer(0.5).timeout
			game._restart()
		else:
			await game.lan.started
	if selected == 9:
		await _work_at(Vector2(2.95, 3.74), &"plates_2", func(): return state.held_item(2) == State.Item.PLATE)
		if host:
			await create_timer(0.5).timeout
	else:
		var start := world.cooks[2].position
		if not host:
			game.hud.top.get_node("Pause").pressed.emit()
			_check(not world.shift_paused and game.page != null, "guest menu keeps playing")
			game.page.get_node("Dialog/Leave").pressed.emit()
			_check(game.exit_prompt.visible and game.lan.active, "confirm before disconnect")
			game.exit_prompt.hide()
			game.page.get_node("Dialog/Primary").pressed.emit()
			# Closing the overlay rebuilds the virtual stick. Its initial
			# resize clears simulated Input actions.
			await process_frame
			var action := "move_forward" if level else "move_right"
			Input.action_press(action)
			var approach_end := Time.get_ticks_msec() + 2000
			# Walk inside reach, not just to the predicted outer edge.
			var plates := world.stations[&"plates"]
			while plates.horizontal_offset(world.cooks[2].global_position).length() > 0.5 and Time.get_ticks_msec() < approach_end:
				await process_frame
			Input.action_release(action)
			await create_timer(0.3).timeout
			_check(world.focused.get(2) == &"plates", "guest reaches plates after reconciliation")
			print("P2 ", world.cooks[2].position, " target ", world.focused)
			# After a stall, share the three two-second budgets. Sending the next
			# press before the previous reply would reuse the old station revision.
			var exchange_end := Time.get_ticks_msec() + 6000
			for expected in [State.Item.PLATE, State.Item.EMPTY, State.Item.PLATE]:
				var sent := Time.get_ticks_msec()
				_press_station(true)
				await create_timer(0.08).timeout
				_press_station(false)
				var deadline := exchange_end if "--stall" in args else Time.get_ticks_msec() + 2000
				while state.held_item(2) != expected and Time.get_ticks_msec() < deadline and not world.shift_paused:
					await process_frame
				if "--stall" in args:
					print("PLATE expected=", expected, " elapsed_ms=", Time.get_ticks_msec() - sent)
				_check(state.held_item(2) == expected, "guest plate exchange expected=%d rev=%d reason=%s" % [
					expected, game.lan.replica.revisions[&"plates"], game.lan.action_error()])
				if state.held_item(2) != expected:
					break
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
			_check(not world.shift_paused and game.page.local_only, "host personal menu keeps playing")
			var elapsed := state.elapsed
			await create_timer(0.2).timeout
			_check(state.elapsed > elapsed, "clock continues while host settings open")
			var old_view := world.zoom_index
			game.page.get_node("Dialog/View").value = 2.3
			_check(is_equal_approx(world.zoom_index,2.3), "continuous local camera")
			game.page.get_node("Dialog/View").value = old_view
			game.page.get_node("Dialog/Room").pressed.emit()
			_check(game.page.room_only, "explicit host room menu")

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
			# Allow reliable pause to arrive even after an ENet retransmit.
			await create_timer(1.2).timeout
			game._resume()
			await create_timer(0.35).timeout
			game._restart()
		else:
			await game.lan.started
		_check(state.clean_plates == 2 and state.held_item(2) == State.Item.EMPTY, "restart")
		if host:
			state.hands[2] = State.Item.FISH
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
		state.interact(1, &"plates")
		_check(state.held_item(1) == State.Item.PLATE, "use an existing plate for the final order")
		state.hands[1] = State.Item.BEEF_WRAP_DISH if selected == 9 else (State.Item.FISH_ROLL if level else State.Item.FISH_PLATE)
		state.interact(1, &"hatch")
		state.advance(state.rules.duration, {})
		world._on_shift_finished()
	else:
		await game.lan.finished
	_check(state.phase == State.Phase.FINISHED and state.served == 1, "result")
	if selected == 9:
		_check(state.awaiting_pickup == 1 and state.in_sink == 0, "dirty plate replicated at return")
	else:
		_check(state.clean_plates == state.rules.plate_stock, "automatic plate return")
