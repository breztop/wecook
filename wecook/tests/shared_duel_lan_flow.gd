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


func tactical(own:String,rival:String,urgent:=false)->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var lines:=label.text.split("\n")
	_check(panel.visible and lines.size()==2 and lines[0].contains(tr(own)) and lines[1].contains(tr(rival)),"actual LAN tactical "+label.text)
	_check(not panel.get_global_rect().intersects(game.hud.players[driver-1].get_global_rect()),"own hand panel clear")
	_check(not game.hud.players[2-driver].visible,"rival held panel hidden")
	_check(label.modulate==(Color("#ffd785") if urgent else Color.WHITE),"correct perspective of tactical warning")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	driver = 1 if host else 2
	own_prefix = "a_" if host else "b_"
	side_sign = -1.0 if host else 1.0
	var seconds := 600
	var plate_clear := "--plate-clear" in args
	for arg in args:
		if arg.begins_with("--minutes="):
			seconds = int(arg.trim_prefix("--minutes=")) * 60
	assert(Match.valid_duration(seconds))
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.lan.match_log.enabled=false
	game.record_path = "user://shared_duel_lan_test.cfg"
	root.add_child(game)
	game.lan.disconnected.connect(func(message): print("DISCONNECT ",message))
	var watchdog := create_timer(150)
	watchdog.timeout.connect(func(): push_error("Shared duel LAN watchdog"); quit(1))
	if not host:
		TranslationServer.set_locale("en")
		await create_timer(.75).timeout
	game._open_lobby("",false,false)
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
		_check(game.lan.switch_mode(&"arena"),"host enters arena district")
	await _until(func(): return game.lan.mode_id==&"arena" and game.page is Game.MapPage and game.page.district==&"arena" and not game._flying and not game._preparing,15,"arena map ready")
	if host:
		game.page.park(1)
		# Select the real map dropdown. _visit remembers the page's
		# actual duration (not a private override), so both peers agree.
		var picker:OptionButton=game.page.duration_picker
		picker.select(Match.DURATIONS.find(seconds))
		picker.item_selected.emit(picker.selected)
		_check(game.page.arena_duration==seconds,"real selected map duration")
		game._visit(1)
	await _until(func(): return game.lan.mode_id == &"versus_shared",12,"real second arena entry")
	duel = game.lan.mode as Clash
	await _until(func(): return duel.phase == Clash.Phase.ROOM,15,"shared waiting room")
	await process_frame
	shared = game.kitchen as Shared
	kitchen = shared
	_check(shared.scene_file_path.ends_with("/shared_arena/kitchen.tscn") and shared.obstacles.size()==4,"registered scene and four pooled barrier slots")
	var s := shared.duel_state()
	_check(duel.duration_seconds==seconds and kitchen.shift_paused,"selected duration in waiting room")
	_check(game.page is Clash.PanelPage,"shared mode room panel")
	_check(game.page.duration_picker.disabled != host,"only room host can choose duration")
	_check(kitchen.actor_ids == [1,2] and game.lan.players.size()==2,"both chefs in one network kitchen")
	_check(kitchen.stations.size()==32 and s.view_team==driver,"same shared fixtures and own private score ledger")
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
	tactical(tr("Factory %ds")%ceili(s.slots[_id("factory")].timer),tr("Carry and place obstacles"))
	await _make_plate(false)
	# Both peers deliver to the opposite serving point with normal movement/use.
	# Use separate north/south corridors through the centre to avoid collision.
	await _go(Vector2(side_sign*10.62,3.55 if host else -3.55),driver,true)
	await _go(Vector2(0,3.55 if host else -3.55),driver,true)
	await _go(Vector2(-side_sign*10.62,3.55 if host else -3.55),driver,true)
	var opposite_hatch:= &"b_hatch" if host else &"a_hatch"
	await _approach(opposite_hatch,Vector2(-side_sign*10.62,3.55),&"move_back")
	_check(s.can_use(driver,opposite_hatch),"opposite hatch preview matches authority")
	await _tap_until(func():return s.held_item(driver)==State.Item.EMPTY,"actual cross-service consumes dish")
	await _until(func():return duel.opponent_served==1,12,"cross-service credited opposite ledger")
	await _go(Vector2(-side_sign*10.62,3.55 if host else -3.55),driver,true)
	await _go(Vector2(0,3.55 if host else -3.55),driver,true)
	await _go(Vector2(side_sign*10.62,3.55 if host else -3.55),driver,true)
	await _until(func():return s.served==1,12,"rival delivers to own ledger")
	await _until(func():return duel.opponent_served==1,12,"both first services observed")
	_check(s.score==100 and duel.opponent_score==100,"equal first dish score")
	await _make_plate(true)
	await _approach(_id("hatch"),Vector2(side_sign*10.62,3.55),&"move_back")
	await _tap_until(func():return s.served==2,"own shrimp service")
	await _until(func():return duel.opponent_served==2,12,"both second services observed")
	_check(s.score==215 and duel.opponent_score==215,"equal second dish score, independent ledgers")
	await _until(func():return s.slots[_id("factory")].timer<=.001,35,"real 30-second factory production")
	if not host:
		await _approach(_id("factory"),Vector2(4.72,0),&"move_forward")
		await _tap_until(func():return s.carrying(2),"guest takes own actual factory crate")
		await _go(Vector2(4.72,3.55),driver,true)
		await _go(Vector2(-8.26,3.55),driver,true)
		await _go(Vector2(-8.26,1.18),driver)
		await _press(&"move_left",3)
		await _until(func():return shared.placement_cell(2)!=null,2,"guest actual valid rival floor")
		await _tap_until(func():return s.lifetimes[0]>0,"guest reliable placement")
	else:
		await _go(Vector2(-12.98,2.36),driver)
	await _until(func():return s.lifetimes[0]>0,20,"both observe real guest obstacle")
	_check(shared.obstacles[0].visible and shared.obstacles[0].collision_layer==1,"both see actual obstacle collider")
	if host:
		var at:=shared.obstacles[0].position
		await _approach(&"barrier_0",Vector2(at.x,at.z+1.1),&"move_forward")
		_press_station(true)
		await create_timer(1.0).timeout
		_press_station(false)
		await create_timer(.35).timeout
		var progress:=s.slots[&"barrier_0"].timer
		await create_timer(.35).timeout
		_check(progress>.5 and progress<2 and is_equal_approx(progress,s.slots[&"barrier_0"].timer),"release stops actual hold")
		await _press_until(func():return s.lifetimes[0]<=0,5,"host clears guest barrier with common hold")
	await _until(func():return s.lifetimes[0]<=0,8,"both observe clear")
	_check(shared.obstacles[0].collision_layer==0,"actual collider removed")
	if host:
		await _approach(_id("factory"),Vector2(-4.72,0),&"move_forward")
		await _tap_until(func():return s.carrying(1),"host takes own factory crate")
		await _go(Vector2(-4.72,3.55),driver,true)
		await _go(Vector2(8.26,3.55),driver,true)
		await _go(Vector2(8.26,1.18),driver)
		await _press(&"move_right",3)
		await _until(func():return shared.placement_cell(1)!=null,2,"host actual rival floor")
		await _tap_until(func():return s.lifetimes[0]>0,"host reliable placement")
	else:
		await _go(Vector2(-8.26,-3.55),driver)
		await _go(Vector2(5.90,-3.55),driver,true)
		await _go(Vector2(5.90,2.36),driver)
	await _until(func():return s.lifetimes[0]>0,20,"both observe reverse placement")
	if not host:
		var at:=shared.obstacles[0].position
		await _go(Vector2(at.x,at.z+1.1),driver)
		await _approach(&"barrier_0",Vector2(at.x,at.z+1.1),&"move_forward")
		await _press_until(func():return s.lifetimes[0]<=0,5,"guest clears obstacle with reliable hold")
	await _until(func():return s.lifetimes[0]<=0,8,"both observe guest clear")
	print("SHARED_DUEL ", args[0], " local=",s.score," rival=",duel.opponent_score," clock=",s.elapsed)
	if host:
		# On the real shared map, an empty-handed player can inspect the
		# rival factory, including its independently changing availability.
		await _approach(&"b_factory",Vector2(4.72,0),&"move_forward")
		var own:=tr("Factory %ds")%ceili(s.slots[&"a_factory"].timer) if s.slots[&"a_factory"].timer>.01 else tr("Take crate")
		tactical("P1 · "+own,"P2 · "+tr(s.action_hint(1,&"b_factory")))
		_check(s.can_use(1,&"b_factory")==(s.slots[&"b_factory"].timer<=.001),"rival factory availability matches real HUD")
		await create_timer(1.0).timeout
		# Use the real host tick-driven bell and result transport, not a
		# synthetic result packet. Both selected ledgers advance together.
		duel.round_data.ticks=seconds*Engine.physics_ticks_per_second-1
	await game.lan.finished
	_check(duel.round_data.totals.size()==2*Match.Stat.COUNT,"both receive complete final ledgers")
	_check(duel.round_data.winner()==0 and duel.round_data.forfeited==0,"identical mirrored service yields the same draw")
	var totals:=duel.round_data.totals
	_check(totals[Match.Stat.SERVED]==2 and totals[Match.Stat.COUNT+Match.Stat.SERVED]==2,"both served two actual dishes")
	_check(is_equal_approx(float(s.elapsed),float(seconds)),"selected duration authoritative bell")
	_check(game.page is Clash.PanelPage and not FileAccess.file_exists(game.record_path),"duel result, no campaign record")
	print("SHARED_DUEL_RESULT ",JSON.stringify(Array(totals)))
	if host:game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(s.team_stats(1)[0]==0 and s.team_stats(2)[0]==0 and s.lifetimes.count(0.0)==4 and s.carried==0,"actual rematch clears both ledgers and crates")
	tactical(tr("Factory %ds")%ceili(s.slots[_id("factory")].timer),tr("Carry and place obstacles"))
	if not host:
		await create_timer(.45).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner()==1 and duel.round_data.forfeited==2,"actual rematch guest forfeits")
	if host:
		await create_timer(1.0).timeout
		_check(game.lan.switch_mode(&"arena"),"return to arena map")
	await _until(func(): return game.lan.mode_id==&"arena" and game.page is Game.MapPage and game.page.district==&"arena" and not game._flying and not game._preparing,15,"returned to arena district")
	if host:
		_check(game.page.selected==1,"retain second venue stop")
		await create_timer(.8).timeout
		game._show_home()
	else:
		await game.lan.disconnected
	print("Shared duel LAN tests: %d failures" % failures)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


func touch_button(title:String,ready:bool)->void:
	if not is_instance_valid(game.touch):return
	game.touch.update_actions(shared,driver)
	_check(game.touch._button_title(&"use_station")==tr(title) and game.touch.available==ready,"actual LAN touch verb/availability expected "+title+" got "+game.touch.verb+" "+str(game.touch.available))


func _make_plate(shrimp:bool)->void:
	var s:=shared.duel_state()
	var stock:="shrimp" if shrimp else "fish"
	var board:="prep_2" if shrimp else "prep"
	var raw:=State.Item.SHRIMP if shrimp else State.Item.FISH
	var cut:=State.Item.CUT_SHRIMP if shrimp else State.Item.CUT_FISH
	var dish:=State.Item.SHRIMP_PLATE if shrimp else State.Item.FISH_PLATE
	await _approach(_id(stock),Vector2(side_sign*(5.9 if shrimp else 12.98),-3.55),&"move_forward")
	await _tap_until(func():return s.held_item(driver)==raw,"actual own ingredient")
	await _approach(_id(board),Vector2(side_sign*(7.08 if shrimp else 11.8),-3.55),&"move_forward")
	await _press_until(func():return s.slots[_id(board)].item==cut,8,"actual board placement and chop")
	await _tap_until(func():return s.held_item(driver)==cut,"actual cut food pickup")
	await _approach(_id("plates"),Vector2(side_sign*9.44,-3.55),&"move_forward")
	_check(s.touch_action_label(driver,_id("plates"))=="Plate","actual shared inherited plate label")
	touch_button("Plate",true)
	await _tap_until(func():return s.held_item(driver)==dish,"actual owned plate")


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
