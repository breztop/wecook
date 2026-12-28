extends "res://tests/lan_flow.gd"

## Two actual LAN peers enter the same shared arena through the lobby.
## All movement, food preparation, interference and clearing are ordinary
## input events. Only the final bell is expedited to avoid a ten-minute test.
const Clash := preload("res://modes/versus_shared/mode.gd")
const Shared := preload("res://modes/versus_shared/shared_kitchen.gd")
const Match := Clash.Match
var duel: Clash
var shared: Shared
var own_prefix: String
var side_sign: float


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	driver = 1 if host else 2
	own_prefix = "a_" if host else "b_"
	side_sign = -1.0 if host else 1.0
	var seconds := 600
	for arg in args:
		if arg.begins_with("--minutes="):
			seconds = int(arg.trim_prefix("--minutes=")) * 60
	assert(Match.valid_duration(seconds))
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.record_path = "user://shared_duel_lan_test.cfg"
	root.add_child(game)
	game.lan.disconnected.connect(func(message): print("DISCONNECT ",message))
	var watchdog := create_timer(85)
	watchdog.timeout.connect(func(): push_error("Shared duel LAN watchdog"); quit(1))
	if not host:
		TranslationServer.set_locale("en")
		await create_timer(.75).timeout
	game._open_lobby()
	var lobby: Game.Lobby = game.page
	lobby.set_online(false)
	lobby.address.text = "127.0.0.1"
	lobby.port.text = args[1]
	if host:
		lobby.host.pressed.emit()
	else:
		lobby.join.pressed.emit()
	await game.lan.map_entered
	if host:
		_check(game.lan.switch_mode(&"versus_shared",seconds),"host selects shared arena and duration")
	await _until(func(): return game.lan.mode_id == &"versus_shared",12,"mode switched")
	duel = game.lan.mode as Clash
	await _until(func(): return duel.phase == Clash.Phase.ROOM,15,"shared waiting room")
	await process_frame
	shared = game.kitchen as Shared
	kitchen = shared
	var s := shared.duel_state()
	_check(duel.duration_seconds==seconds and kitchen.shift_paused,"selected duration in waiting room")
	_check(game.page is Clash.PanelPage,"shared mode room panel")
	_check(game.page.duration_picker.disabled != host,"only room host can choose duration")
	_check(kitchen.actor_ids == [1,2] and game.lan.players.size()==2,"both chefs in one network kitchen")
	_check(kitchen.stations.size()==26 and s.view_team==driver,"same shared fixtures and own private score ledger")
	if host:
		_check(game.lan._sender_channel(game.lan.guest)==null,"reject guest input before start")
	else:
		await _until(func(): return duel.seats == 1, 10, "host ready")
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		_check(game.lan._sender_channel(game.lan.guest)==game.lan.replica,"guest actions use the single host world replica")
	_check(s.rules.duration==seconds and s.rules.order_schedule.size()==Match.ticket_count(seconds),"same selected schedule")
	_check(not duel.set_duration(300),"duration cannot change mid-round")
	_check(kitchen.follow_actor==driver and root.get_camera_3d()==kitchen.camera,"one camera following this peer")
	# Both players cook the same actual first order. Guest intentionally
	# waits at its own hatch until the host score appears on the wire.
	await _approach(_id("fish"),Vector2(side_sign*12.98,-3.55),&"move_forward")
	await _tap_until(func(): return s.held_item(driver)==State.Item.FISH,"own raw fish")
	await _approach(_id("prep"),Vector2(side_sign*11.8,-3.55),&"move_forward")
	await _press_until(func(): return s.slots[_id("prep")].item==State.Item.CUT_FISH,8,"own board place and chop")
	await _tap_until(func(): return s.held_item(driver)==State.Item.CUT_FISH,"take sliced fish")
	await _approach(_id("plates"),Vector2(side_sign*9.44,-3.55),&"move_forward")
	await _tap_until(func(): return s.held_item(driver)==State.Item.FISH_PLATE,"own sashimi plate")
	await _approach(_id("hatch"),Vector2(side_sign*10.62,3.55),&"move_back")
	if not host:
		await _until(func(): return duel.opponent_served==1,8,"host service visible on guest")
		_check(s.served==0 and s.matching_order(State.Item.FISH_PLATE)>=0,"host service does not consume guest order")
	await _tap_until(func(): return s.served==1,"own serving hatch")
	_check(s.score==100,"same points for the same first order")
	await _until(func(): return duel.opponent_served==1,8,"both service tallies received")
	_check(duel.opponent_score==100,"both peers observe equal score and service")
	if host:
		_check(s.team_stats(1)==s.team_stats(2),"host's two ledgers agree for identical orders")
	# Guest leaves its eastern kitchen via the open southern promenade,
	# crosses x=0 to the western market, and reaches the rival switch.
	# Host approaches the other side of the switch as defender.
	if host:
		await _go(Vector2(-10.62,-2.35),driver)
		await _approach(&"a_switch",Vector2(-4.72,-2.35),&"move_back")
	else:
		await _go(Vector2(0,3.55),driver,true)
		await _go(Vector2(-4.72,3.55),driver,true)
		await _approach(&"a_switch",Vector2(-4.72,0),&"move_forward")
		_check(shared.cooks[2].position.x < -3.5,"guest physically crosses the shared road")
		await _tap_until(func(): return s.blocked(1),"rival switch press reaches host")
	await _until(func(): return s.blocked(1),10,"both peers observe active obstacle")
	_check(shared.cooks[2].position.x < -3.5,"both peers observe guest in western kitchen")
	_check(shared.obstacles[0].visible and shared.obstacles[0].collision_layer==1,"same physical obstacle visible and blocking")
	_check(s.slots[&"a_switch"].timer > s.COOLDOWN-s.ACTIVE_FOR,"same active countdown state")
	if host:
		# Let a weak-link guest receive an active snapshot before clearing.
		await create_timer(.95).timeout
		await _tap_until(func(): return not s.blocked(1),"defender clears from the same shared switch")
	await _until(func(): return not s.blocked(1),5,"clearing replicated")
	_check(not shared.obstacles[0].visible and shared.obstacles[0].collision_layer==0,"both peers observe crate removal")
	_check(s.slots[&"a_switch"].timer>0.0 and s.slots[&"a_switch"].timer<=s.COOLDOWN-s.ACTIVE_FOR+.01,"clearing did not reset recharge")
	_check(not s.can_use(driver,_id("switch") if host else &"a_switch"),"switch cannot be immediately reused")
	print("SHARED_DUEL ", args[0], " local=",s.score," rival=",duel.opponent_score," clock=",s.elapsed)
	if host:
		await create_timer(1.0).timeout
		# Use the real host tick-driven bell and result transport, not a
		# synthetic result packet. Both selected ledgers advance together.
		duel.round_data.ticks=seconds*Engine.physics_ticks_per_second-1
	await game.lan.finished
	_check(duel.round_data.totals.size()==2*Match.Stat.COUNT,"both receive complete final ledgers")
	_check(duel.round_data.winner()==0 and duel.round_data.forfeited==0,"identical mirrored service yields the same draw")
	var totals:=duel.round_data.totals
	_check(totals[Match.Stat.SERVED]==1 and totals[Match.Stat.COUNT+Match.Stat.SERVED]==1,"both served one order")
	_check(is_equal_approx(float(s.elapsed),float(seconds)),"selected duration authoritative bell")
	_check(game.page is Clash.PanelPage and not FileAccess.file_exists(game.record_path),"duel result, no campaign record")
	print("SHARED_DUEL_RESULT ",JSON.stringify(Array(totals)))
	if host:
		await create_timer(1.0).timeout
		game._show_home()
	else:
		await game.lan.disconnected
	print("Shared duel LAN tests: %d failures" % failures)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


func _id(id: String) -> StringName:
	return StringName(own_prefix+id)


func _until(condition: Callable, timeout: float, description: String) -> void:
	var deadline:=Time.get_ticks_msec()+roundi(timeout*1000)
	while not condition.call() and Time.get_ticks_msec()<deadline:
		await process_frame
	if not condition.call():
		_check(false,description)
		quit(1)


func _approach(id: StringName, where: Vector2, facing: StringName) -> void:
	await _go(where,driver)
	await create_timer(.18).timeout
	if kitchen.focused.get(driver,&"")!=id:
		await _press(facing,3)
		await create_timer(.15).timeout
	await _until(func(): return kitchen.focused.get(driver,&"")==id,2,"focus on "+String(id))


func _tap_until(done: Callable, description: String) -> void:
	_press_station(true)
	await create_timer(.12).timeout
	_press_station(false)
	await _until(done,3,description)
	# Allow station revision and held-input release to propagate.
	await create_timer(.2).timeout


func _press_until(done: Callable, timeout: float, description: String) -> void:
	_press_station(true)
	await _until(done,timeout,description)
	_press_station(false)
	await create_timer(.22).timeout
