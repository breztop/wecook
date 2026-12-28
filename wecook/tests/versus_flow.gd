extends "res://tests/lan_flow.gd"

const Duel := preload("res://modes/versus/mode.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	var full := "--full-duel" in args
	var online := "--online" in args
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.lan.relay_test = "--relay" in args
	game.record_path = "user://duel_test.cfg"
	root.add_child(game)
	var watchdog := create_timer(230 if full else 63)
	watchdog.timeout.connect(func(): push_error("Duel timed out"); quit(1))
	game.lan.disconnected.connect(func(message): print("DISCONNECT ", message))
	if not host:
		TranslationServer.set_locale("en")
		await create_timer(2.5 if online else 0.75).timeout
	game._open_lobby()
	var lobby: Game.Lobby = game.page
	lobby.set_online(online)
	lobby.address.text = args[1] if online else "127.0.0.1"
	lobby.port.text = args[2] if online else args[1]
	if host:
		lobby.host.pressed.emit()
	else:
		lobby.join.pressed.emit()
	await game.lan.map_entered
	if host:
		game.lan.switch_mode(&"versus")
	await game.lan.mode_entered
	var duel := game.lan.mode as Duel
	game.lan.disconnected.connect(func(message):
		if duel.phase == Duel.Phase.LOADING:
			push_error(message)
			quit(1)
	)
	await duel.room_opened
	await process_frame
	kitchen = game.kitchen
	_check(game.page is Duel.PanelPage and kitchen.shift_paused, "waiting room")
	_check(kitchen.actor_ids == [1] and not kitchen.co_op and game.lan.players.size() == 1, "solo seat")
	_check(kitchen.state.rules.order_schedule.size() == 22 and game.level_rules.duration == 135, "isolated timetable")
	if host:
		var other := duel.background.world
		_check(game.lan._sender_channel(game.lan.guest) == null, "waiting room rejects inputs")
		_check(kitchen.get_world_3d() != other.get_world_3d(), "physics isolation")
		_check(kitchen.state.slots[&"prep"] != other.state.slots[&"prep"], "station isolation")
		_check(kitchen.cooks[1].position == other.cooks[1].position, "same spawn")
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(game.lan.epoch == 2 and kitchen.state.elapsed == 0 and game.page == null, "shared start")
	if host:
		_check(game.lan._sender_channel(1).kitchen == kitchen, "host input routed locally")
		_check(game.lan._sender_channel(game.lan.guest).kitchen == duel.background.world, "guest input routed privately")
		_check(game.lan._sender_channel(-1) == null, "unknown peer rejected")
	print("DUEL START ", game.lan.net.tick())
	await create_timer(0.2).timeout
	game._pause()
	_check(not kitchen.shift_paused and not game.page.get_node("Dialog/Room").visible, "no room pause")
	game._pause()
	await _make_sushi(0)
	await create_timer(0.5).timeout
	_check(kitchen.state.served == 1 and kitchen.state.score == 100, "solo service")
	print("SERVED ", kitchen.state.elapsed, " opponent ", duel.opponent_score)
	while kitchen.state.elapsed < (35 if host else 33):
		await process_frame
	_check(duel.opponent_score == 100 and duel.score_bar.theirs.text == "100", "public score")
	_check(not game.hud.bottom.get_node("ScoreBadge").visible, "no campaign goals")
	var scores := duel.score_bar.get_global_rect()
	_check(not scores.intersects(game.hud.top.get_node("Pause").get_global_rect()), "scores clear menu")
	_check(game.hud.cards[3].is_visible_in_tree() and not scores.intersects(game.hud.cards[3].get_global_rect()), "scores clear fourth order")
	if host:
		print("Host physics frame %.2f ms, static memory %.1f MiB" % [
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576])
	if host and not full:
		var skip := 178.0 - kitchen.state.elapsed
		kitchen.state.advance(skip, {})
		duel.background.world.state.advance(skip, {})
		duel.round_data.ticks = 178 * Engine.physics_ticks_per_second
	await game.lan.finished
	_check(kitchen.state.elapsed == 180 and duel.round_data.winner() == 0, "bell and tie")
	_check(duel.round_data.totals == PackedInt32Array([0,1,18,1,100,0,1,18,1,100]), "identical result")
	_check(game.page is Duel.PanelPage and not FileAccess.file_exists(game.record_path), "no campaign record")
	if host:
		var late := game.lan.replica.use_payload(1, 1, false, &"")
		_check(game.lan._on_use(game.lan.guest, late) == &"inactive", "no input after bell")
		game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(game.lan.epoch == 3 and kitchen.state.served == 0 and duel.opponent_score == 0, "rematch")
	if host:
		var old := game.lan.replica.use_payload(1, 2, false, &"")
		_check(game.lan._on_use(game.lan.guest, old) == &"old_round", "stale use")
	else:
		await create_timer(0.4).timeout
		game._pause()
		game.page.get_node("Dialog/Leave").pressed.emit()
		game.exit_prompt.confirmed.emit()
	await game.lan.finished
	_check(duel.round_data.winner() == 1 and duel.round_data.forfeited == 2, "guest forfeit")
	await create_timer(0.5).timeout
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		await create_timer(0.5).timeout
		duel.forfeit()
	else:
		await game.lan.finished
	_check(duel.round_data.winner() == 2 and duel.round_data.forfeited == 1, "host forfeit")
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		await create_timer(0.5).timeout
		game._show_home()
	else:
		var reason: String = await game.lan.disconnected
		_check(reason == "Connection lost. Match void." and game.page is Game.Lobby, "disconnect voids match")
		_check(game.kitchen == null and game.page.mode_id == &"adventure" and game.page.capacity == 2, "disconnect returns to unified lobby")
		game._show_home()
	await _frames(3)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))
