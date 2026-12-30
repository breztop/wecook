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
	var watchdog := create_timer(150 if plate_clear else 115)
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
	_check(shared.scene_file_path.ends_with("/shared_arena/kitchen.tscn") and is_equal_approx(shared.obstacles[0].position.x,-11.21) and is_equal_approx(shared.obstacles[1].position.x,11.21),"registered scene and mirrored hazard lane")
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
	tactical("Ready","Switch ready")
	# Both peers actually make fish. Guest stages its finished plate on
	# its own counter before attacking west; host waits with a matching
	# dish and uses the physical eastern bypass to serve before expiry.
	await _make_plate(false)
	if not host:
		await _approach(_id("work_4"),Vector2(9.44,3.55),&"move_back")
		await _tap_until(func():return s.held_item(driver)==State.Item.EMPTY and s.slots[_id("work_4")].item==State.Item.FISH_PLATE,"actual guest stages its own fish before attack")
		await _go(Vector2(0,3.55),driver,true)
		await _go(Vector2(-4.72,3.55),driver,true)
		await _approach(&"a_switch",Vector2(-4.72,0),&"move_forward")
		_check(shared.cooks[2].position.x < -3.5,"guest actually crosses shared road")
		touch_button("Block",true)
		await _tap_until(func():return s.blocked(1),"guest places actual west obstacle")
	await _until(func():return s.blocked(1),16,"two peers observe active west obstacle")
	_check(shared.obstacles[0].visible and shared.obstacles[0].collision_layer==1 and shared.hazard_materials[0].emission_enabled,"replicated real west crate")
	if host:
		game._refresh_hud()
		var label:Label=game.hud.bottom.get_node("Feedback/Coach")
		_check(label.modulate==Color("#ffd785") and label.text.contains(tr("Serve first %ds")%ceili(s.slots[&"a_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)),"host matching finished dish has actual priority")
		# Current x=-9.44 is the open east side of the west crate.
		await _go(Vector2(-9.44,3.55),driver)
		await _approach(_id("hatch"),Vector2(-10.62,3.55),&"move_back")
		await _tap_until(func():return s.served==1,"host serves fish via physical bypass")
		_check(s.score==100 and s.blocked(1),"real fish served before west crate auto-clears")
		print("CLASH BYPASS served ",s.score," left ",s.slots[&"a_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)
	else:
		game._refresh_hud()
		var label:Label=game.hud.bottom.get_node("Feedback/Coach")
		_check(label.modulate==Color.WHITE and label.text.contains(tr("Crate %ds")%ceili(s.slots[&"a_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)),"guest actual rival crate countdown")
		await _until(func(): return duel.opponent_served==1,8,"host service during interference visible to guest")
		_check(s.served==0 and s.matching_order(State.Item.FISH_PLATE)>=0 and s.slots[_id("work_4")].item==State.Item.FISH_PLATE,"host serving does not consume staged guest food/order")
		await _go(Vector2(-4.72,3.55),driver)
		await _go(Vector2(9.44,3.55),driver,true)
		await _approach(_id("work_4"),Vector2(9.44,3.55),&"move_back")
		await _tap_until(func():return s.held_item(driver)==State.Item.FISH_PLATE,"guest physically retrieves staged own fish")
		await _approach(_id("hatch"),Vector2(10.62,3.55),&"move_back")
		await _tap_until(func():return s.served==1,"guest actual first service")
	_check(s.score==100,"same first dish points")
	await _until(func():return duel.opponent_served==1,12,"both first services observed")
	_check(duel.opponent_score==100 and not s.blocked(1) and not shared.obstacles[0].visible,"west obstacle naturally expires, equal actual service")
	print("CLASH FISH ",args[0]," ",s.score," elapsed ",s.elapsed)
	# The original 8/32s tickets continue during attacks. Both physically
	# chop the second shrimp; no artificial elapsed jump until final bell.
	await _make_plate(true)
	await _approach(_id("hatch"),Vector2(side_sign*10.62,3.55),&"move_back")
	await _tap_until(func():return s.served==2,"actual second shrimp service")
	_check(s.score==215,"actual two different dishes and streak")
	await _until(func():return duel.opponent_served==2,12,"both second services observed")
	_check(duel.opponent_score==215,"both see actual second score")
	print("CLASH SHRIMP ",args[0]," ",s.score," elapsed ",s.elapsed)
	# Reverse roles. Guest occupies its actual pad before host reaches
	# the rival switch, proving readiness/prompt and authoritative use
	# agree. Guest then leaves the footprint and clears the real attack.
	if host:
		await _go(Vector2(0,3.55),driver,true)
		await _go(Vector2(4.72,3.55),driver,true)
		await _approach(&"b_switch",Vector2(4.72,0),&"move_forward")
		await _until(func():return shared.obstacle_blocker(2)==1,20 if plate_clear else 5,"actual guest occupies east pad")
		_check(not s.can_use(1,&"b_switch") and s.action_hint(1,&"b_switch")=="A player is in the obstacle area","busy actual state/action prompt")
		touch_button("Block",false)
		_press_station(true)
		await create_timer(.14).timeout
		_press_station(false)
		await create_timer(.25).timeout
		_check(not s.blocked(2) and s.slots[&"b_switch"].timer==0,"actual busy press does not start crate or cooldown")
		await _until(func():return s.can_use(1,&"b_switch"),5,"real guest moves off east pad")
		touch_button("Block",true)
		# Genuine host dash parallel to the switch. During its first
		# movement tick the switch remains in reach but Use is disabled.
		Input.action_press("move_right")
		Input.action_press("dash")
		await _until(func():return shared.cooks[1].dash_left>0.0,1,"real host dash begins by rival switch")
		Input.action_release("dash")
		Input.action_release("move_right")
		game._refresh_hud()
		var dash_label:Label=game.hud.bottom.get_node("Feedback/Coach")
		_check(dash_label.text.contains(tr("Wait dash")) and not dash_label.text.contains(tr("Place crate")),"real LAN tactical acknowledges dash before block")
		touch_button("Use",false)
		await _until(func():return shared.cooks[1].dash_left<=0.0,1,"host finishes real dash")
		await _approach(&"b_switch",Vector2(4.72,0),&"move_forward")
		touch_button("Block",true)
		await _tap_until(func():return s.blocked(2),"host places real east obstacle")
	else:
		# Carry one actual raw item to occupy the pad. The attacker must
		# refuse this footprint, then the defender can safely stage its
		# food at the nearby own counter and clear, not discard it.
		if plate_clear:
			# Stage a genuine owned blank, then chop a genuine shrimp
			# before occupying the protected pad. The original crate
			# duration starts only after the actual later attack.
			await _approach(_id("plates"),Vector2(9.44,-3.55),&"move_forward")
			await _tap_until(func():return s.held_item(driver)==State.Item.PLATE,"actual spare owned blank")
			await _approach(_id("work_3"),Vector2(4.72,-3.55),&"move_forward")
			await _tap_until(func():return s.slots[_id("work_3")].item==State.Item.PLATE and s.held_item(driver)==State.Item.EMPTY,"real blank staged")
		await _approach(_id("shrimp"),Vector2(5.9,-3.55),&"move_forward")
		await _tap_until(func():return s.held_item(driver)==State.Item.SHRIMP,"guest real shrimp before pad defense")
		if plate_clear:
			await _approach(_id("prep_2"),Vector2(7.08,-3.55),&"move_forward")
			await _press_until(func():return s.slots[_id("prep_2")].item==State.Item.CUT_SHRIMP,8,"real cut before pad defense")
			await _tap_until(func():return s.held_item(driver)==State.Item.CUT_SHRIMP,"actual prepared shrimp for staged plate")
		await _go(Vector2(11.21,-3.55),driver,true)
		await _go(Vector2(11.21,0),driver,true)
		await _until(func():return shared.obstacle_blocker(2)==1,3,"guest physically occupies east pad")
		await _until(func():return shared.cooks[1].position.distance_to(Vector3(4.72,0,0))<.35,12,"host actually reaches east switch")
		await create_timer(1.15).timeout
		_check(not s.blocked(2),"busy press has not dropped obstruction onto guest")
		await _go(Vector2(11.21,-2.35),driver)
		await _approach(_id("work_3"),Vector2(4.72,-3.55),&"move_forward")
	await _until(func():return s.blocked(2),5,"both observe reverse actual attack")
	_check(shared.obstacles[1].visible and shared.obstacles[1].collision_layer==1 and shared.hazard_materials[1].emission_enabled,"actual east crate visible/collidable")
	if not host:
		game._refresh_hud()
		var stage_label:Label=game.hud.bottom.get_node("Feedback/Coach")
		var advice:="Plate on counter %ds" if plate_clear else "Stage item %ds"
		_check(stage_label.modulate==Color("#ffd785") and stage_label.text.contains(tr(advice)%ceili(s.slots[&"b_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)),"real guest safe-stage tactical action")
		if plate_clear:
			var plan:=s.resolve_hand_plan(driver,_id("work_3"))
			_check(plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_SURFACE and plan.z==State.Item.SHRIMP_PLATE and s.touch_action_label(driver,_id("work_3"))=="Plate","real owned counter plate plan under active crate")
			touch_button("Plate",true)
			await _tap_until(func():return s.held_item(driver)==State.Item.EMPTY and s.slots[_id("work_3")].item==State.Item.SHRIMP_PLATE,"real guest completes staged dish and frees hand")
			print("CLASH PLATE UNDER BLOCK ",s.elapsed," remaining ",s.slots[&"b_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)
		else:
			touch_button("Place",true)
			await _tap_until(func():return s.held_item(driver)==State.Item.EMPTY and s.slots[_id("work_3")].item==State.Item.SHRIMP,"real guest stages owned raw shrimp without waste")
		await _approach(&"b_switch",Vector2(4.72,-2.35),&"move_back")
		touch_button("Clear",true)
		var remain:=ceili(s.slots[&"b_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR)
		game._refresh_hud()
		var label:Label=game.hud.bottom.get_node("Feedback/Coach")
		_check(label.modulate==Color("#ffd785") and label.text.contains(tr("Clear %ds")%remain),"guest actual defender clear action")
		var actual_left:float=s.slots[&"b_switch"].timer-s.COOLDOWN+s.ACTIVE_FOR
		print("CLASH DEFENSE before clear remaining ",actual_left)
		_check(actual_left>.20,"real clear is still available before natural expiry")
		await _tap_until(func():return not s.blocked(2),"guest clears east crate")
	await _until(func():return not s.blocked(2),5,"clear replicated on both")
	_check(not shared.obstacles[1].visible and shared.obstacles[1].collision_layer==0 and not shared.hazard_materials[1].emission_enabled,"actual cleared east obstacle")
	_check(s.slots[&"b_switch"].timer>0 and s.slots[&"b_switch"].timer<=11.01 and not s.can_use(driver,&"b_switch"),"original recharge not reset by clearing")
	if not host:
		touch_button("Clear",false)
		_check(s.slots[_id("work_3")].item==(State.Item.SHRIMP_PLATE if plate_clear else State.Item.SHRIMP),"actual preserved own food after defense")
		if plate_clear:
			await _approach(_id("plates"),Vector2(9.44,-3.55),&"move_forward")
			await _tap_until(func():return s.held_item(driver)==State.Item.PLATE,"actual fresh blank for swap")
			await _approach(_id("work_3"),Vector2(4.72,-3.55),&"move_forward")
			_check(s.resolve_hand(driver,_id("work_3"))==State.HandAction.PLATE_SWAP and s.touch_action_label(driver,_id("work_3"))=="Swap","real own canonical swap")
			touch_button("Swap",true)
			await _tap_until(func():return s.held_item(driver)==State.Item.SHRIMP_PLATE and s.slots[_id("work_3")].item==State.Item.PLATE,"real completed dish and blank preserved by swap")
			await _approach(_id("work_2"),Vector2(8.26,-3.55),&"move_forward")
			await _tap_until(func():return s.slots[_id("work_2")].item==State.Item.SHRIMP_PLATE and s.held_item(driver)==State.Item.EMPTY,"actual safe second worktop for finished dish")
	if plate_clear:
		await _until(func():return s.slots[&"b_work_3"].item==State.Item.PLATE and s.slots[&"b_work_2"].item==State.Item.SHRIMP_PLATE,18,"both observe real exchanged blank and same finished dish")
		_check(s.resolve_hand_plan(1,&"b_work_2").x==State.HandAction.REJECT and s.touch_action_label(1,&"b_work_2").is_empty(),"rival still cannot use finished enemy worktop")
		print("CLASH PLATE CLEAR LAN ",args[0]," elapsed ",s.elapsed," crate recharge ",s.slots[&"b_switch"].timer," both original dishes ",s.team_stats(1)[1],"/",s.team_stats(2)[1])
	print("CLASH REVERSE busy refused and defender cleared ",args[0]," elapsed ",s.elapsed)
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
	_check(totals[Match.Stat.SERVED]==2 and totals[Match.Stat.COUNT+Match.Stat.SERVED]==2,"both served two actual dishes")
	_check(is_equal_approx(float(s.elapsed),float(seconds)),"selected duration authoritative bell")
	_check(game.page is Clash.PanelPage and not FileAccess.file_exists(game.record_path),"duel result, no campaign record")
	print("SHARED_DUEL_RESULT ",JSON.stringify(Array(totals)))
	if host:game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(s.team_stats(1)[0]==0 and s.team_stats(2)[0]==0 and not s.blocked(1) and not s.blocked(2),"actual rematch clears both ledgers and crates")
	tactical("Ready","Switch ready")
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
