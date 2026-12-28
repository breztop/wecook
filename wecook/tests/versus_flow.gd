extends "res://tests/lan_flow.gd"

const Duel := preload("res://modes/versus/mode.gd")
const Match := Duel.Match


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	var full := "--full-duel" in args
	var online := "--online" in args
	var seconds := 600
	for arg in args:
		if arg.begins_with("--minutes="):
			seconds = int(arg.trim_prefix("--minutes=")) * 60
	assert(Match.valid_duration(seconds))
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.lan.relay_test = "--relay" in args
	game.record_path = "user://duel_test.cfg"
	root.add_child(game)
	var watchdog := create_timer(seconds + 50 if full else 85)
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
	await duel.room_opened
	await process_frame
	kitchen = game.kitchen
	_check(game.page is Duel.PanelPage and kitchen.shift_paused, "waiting room")
	_check(kitchen.actor_ids == [1] and not kitchen.co_op, "solo seat")
	_check(duel.independent_local and game.lan.players.is_empty() and not kitchen.flight.replica, "no opponent actor or state replication")
	for child in kitchen.get_children():
		_check(not child is SubViewport, "no hidden opponent kitchen")
	_check(game.lan._sender_channel(game.lan.guest) == null, "reject generic peer kitchen actions")
	if host:
		var picker: OptionButton = game.page.duration_picker
		picker.select(Match.DURATIONS.find(seconds))
		picker.item_selected.emit(picker.selected)
	while duel.duration_seconds != seconds:
		await process_frame
	_check(game.page.duration_picker.disabled != host, "host-only duration selection")
	if not host:
		while duel.seats != 1:
			await process_frame
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(kitchen.state.rules.duration == seconds and kitchen.state.rules.order_schedule.size() == Match.ticket_count(seconds), "shared selected schedule")
	_check(not duel.set_duration(300), "duration locked while playing")
	var sender: int = game.lan.guest if host else 1
	var score_before := duel.opponent_score
	var hand_before := kitchen.state.held_item(1)
	# Wrong epoch and malformed counters must never alter the kitchen or public tally.
	duel.receive(sender, PackedInt32Array([Duel.Event.PROGRESS, game.lan.epoch-1, 99999, 100, 1, 0, 1, 0]).to_byte_array())
	duel.receive(sender, PackedInt32Array([Duel.Event.PROGRESS, game.lan.epoch, 99999, -1, 999, 0, 0, 0]).to_byte_array())
	_check(duel.opponent_score == score_before and kitchen.state.held_item(1) == hand_before, "stale/malformed metrics ignored")
	await create_timer(0.2).timeout
	game._pause()
	_check(not kitchen.shift_paused and not game.page.get_node("Dialog/Room").visible, "personal menu does not pause race")
	game._pause()
	await _make_sushi(0)
	_check(kitchen.state.served == 1 and kitchen.state.score == 100, "actual locally simulated sashimi")
	while kitchen.state.elapsed < 35:
		await process_frame
	_check(duel.opponent_score == 100 and duel.opponent_served == 1 and duel.score_bar.theirs.text == "100", "rival score/progress only")
	_check(not game.hud.bottom.get_node("ScoreBadge").visible, "no campaign goals")
	print("SCORE RACE ", "host" if host else "guest", " elapsed ", kitchen.state.elapsed, " static MiB ", Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576)
	if not full:
		# Both processes advance toward the same selected deadline without
		# repeating the physics loop for 5/10/15 minutes.
		duel.start_tick -= (seconds - 37) * Engine.physics_ticks_per_second
	await game.lan.finished
	_check(is_equal_approx(kitchen.state.elapsed, float(seconds)) and duel.round_data.winner() == 0, "selected bell and common result")
	var totals: PackedInt32Array = duel.round_data.totals
	_check(totals.size() == 2 * Match.Stat.COUNT and totals[Match.Stat.SERVED] == 1 and totals[Match.Stat.COUNT + Match.Stat.SERVED] == 1, "both final service tallies")
	_check(game.page is Duel.PanelPage and not FileAccess.file_exists(game.record_path), "no campaign record")
	if host:
		game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(kitchen.state.served == 0 and duel.opponent_score == 0 and duel.opponent_served == 0, "rematch")
	if not host:
		await create_timer(0.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner() == 1 and duel.round_data.forfeited == 2, "guest forfeit")
	await create_timer(0.5).timeout
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		await create_timer(0.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner() == 2 and duel.round_data.forfeited == 1, "host forfeit")
	if host:
		game._show_home()
	else:
		await game.lan.disconnected
	await _frames(3)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))
