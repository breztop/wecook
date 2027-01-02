extends "res://tests/lan_flow.gd"
## Actual LAN room, ordinary keyboard/device actions, and real thermal work.
## After two different dishes and washing, only the remaining bell is advanced.
const Duel := preload("res://modes/versus/mode.gd")
const Match := Duel.Match
const Arena := preload("res://modes/versus/arena_catalog.gd")
var duel: Duel


func until(done:Callable, seconds:float, message:String)->void:
	var deadline:=Time.get_ticks_msec()+roundi(seconds*1000)
	while not done.call() and Time.get_ticks_msec()<deadline:await process_frame
	if not done.call():
		_check(false,message)
		quit(1)


# Align one genuine press to the physics clock. The inherited pathfinder
# moves along the real keyboard walkable aisles and checks actual focus.
func _use(station:StringName,frames:int=1,actor:int=1)->void:
	_check(kitchen.focused.get(actor,&"")==station,"physical focus "+String(station))
	var state:=kitchen.state
	var slot:State.Slot=state.slots[station]
	var held:=state.held_item(actor)
	var title:=""
	if slot.kind==State.Kind.RANGE and held==State.Item.PASTA and slot.item==State.Item.POT:title="Boil pasta"
	elif slot.kind==State.Kind.PAN and held==State.Item.PASTA_DISH and slot.item in State.HOT:title="Add topping"
	if not title.is_empty():
		_check(state.can_use(actor,station) and preload("res://ui/touch_pad.gd").station_verb(state,actor,station)==title,"actual canonical pasta verb "+title)
		if "--touch" in OS.get_cmdline_user_args():
			_check(is_instance_valid(game.touch),"actual touch control available")
			if is_instance_valid(game.touch):
				game.touch.update_actions(kitchen,actor)
				_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"real pasta touch button "+title)
		print("PASTA LAN ACTION ",title," elapsed ",state.elapsed)
	_press_station(true)
	await create_timer(maxf(.14,float(frames)/60.0)).timeout
	_press_station(false)
	await create_timer(.12).timeout


func make_pasta(source:StringName,board:StringName,pot:StringName,pan:StringName,cut:State.Item,hot:State.Item,dish:State.Item)->void:
	var s:=kitchen.state
	await _sushi_visit(&"pasta")
	_check(s.held_item(1)==State.Item.PASTA,"actual dry pasta")
	await _sushi_visit(pot)
	_check(s.slots[pot].item==State.Item.PASTA_RAW,"actual pot loaded")
	await _sushi_visit(source)
	await _sushi_visit(board,ceili(s.rules.chop_time*60)+8)
	await _sushi_visit(board)
	_check(s.held_item(1)==cut,"real chopping via held Use")
	await _sushi_visit(pan)
	_check(s.slots[pan].item==State.PAN_FOOD[cut],"actual topping in skillet")
	await _sushi_visit(&"plates")
	await until(func():return s.slots[pot].item==State.Item.PASTA_READY and s.slots[pan].item==hot,20,"actual two thermal processes ready")
	await _sushi_visit(pot)
	_check(s.held_item(1)==State.Item.PASTA_DISH and s.slots[pot].item==State.Item.POT,"canonical pasta plate and original pot")
	await _sushi_visit(pan)
	_check(s.held_item(1)==dish and s.slots[pan].item==State.Item.SKILLET,"canonical combined pasta and skillet retained")
	await until(func():return s.matching_order(dish)>=0,35,"actual order released")
	var count:=s.served
	await _sushi_visit(&"hatch")
	_check(s.served==count+1 and s.held_item(1)==State.Item.EMPTY,"actual matching service")
	print("PASTA LAN ", "host" if host else "guest"," served ",s.served," at real ",s.elapsed," score ",s.score)


func _run()->void:
	var args:=OS.get_cmdline_user_args()
	host=args[0]=="host"
	driver=1
	var barrier:=""
	for arg in args:
		if arg.begins_with("--verification-barrier="):barrier=arg.trim_prefix("--verification-barrier=")
	_check(not barrier.is_empty() and barrier.is_absolute_path() and DirAccess.dir_exists_absolute(barrier),"fresh paired verification directory required")
	if failures!=0:quit(1);return
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	game.record_path="user://pasta_duel_test.cfg"
	root.add_child(game)
	var watchdog:=create_timer(240)
	watchdog.timeout.connect(func():push_error("pasta arena watchdog");quit(1))
	if not host:
		TranslationServer.set_locale("en")
		await create_timer(.75).timeout
	game._open_lobby("",false,false)
	var lobby:Game.Lobby=game.page
	lobby.set_online(false);lobby.address.text="127.0.0.1";lobby.port.text=args[1]
	if host:lobby.host.pressed.emit()
	else:lobby.join.pressed.emit()
	await game.lan.map_entered
	if host:_check(game.lan.switch_mode(&"arena"),"actual arena district switch")
	await until(func():return game.lan.mode_id==&"arena" and game.page is Game.MapPage and game.page.district==&"arena" and not game._flying and not game._preparing,14,"arena district available")
	if host:
		game.page.park(8)
		game._visit(8)
	await until(func():return game.lan.mode_id==&"versus_pasta",14,"real ninth map entry")
	duel=game.lan.mode as Duel
	await until(func():return duel.phase==Duel.Phase.ROOM,12,"actual room")
	await process_frame
	kitchen=game.kitchen
	_check(kitchen.scene_file_path==Arena.SCENES[8] and kitchen.stations.size()==22,"actual registered pasta arena")
	_check(kitchen.actor_ids==[1] and not kitchen.co_op and duel.independent_local and not kitchen.flight.replica,"solo seat, public progress only")
	_check(game.lan.players.is_empty() and game.lan._sender_channel(game.lan.guest)==null,"no rival inventory replication")
	if host:
		var picker:OptionButton=game.page.duration_picker
		picker.select(0);picker.item_selected.emit(picker.selected)
	else:
		await until(func():return duel.seats==1,10,"host ready")
	game.page.ready_button.pressed.emit()
	await game.lan.started
	var s:=kitchen.state
	_check(s.rules.duration==300 and s.rules.order_schedule.size()==Match.ticket_count(300,26) and s.clean_plates==2,"real chosen five-minute schedule with finite plates")
	var firstpot:=&"stove" if host else &"stove_2"
	var secondpot:=&"stove_2" if host else &"stove"
	var firstpan:=&"pan" if host else &"pan_2"
	var secondpan:=&"pan_2" if host else &"pan"
	await make_pasta(&"tomato",&"prep",firstpot,firstpan,State.Item.CUT_TOMATO,State.Item.HOT_TOMATO,State.Item.TOMATO_PASTA_DISH)
	await make_pasta(&"mushroom",&"prep_2",secondpot,secondpan,State.Item.CUT_MUSHROOM,State.Item.HOT_MUSHROOM,State.Item.MUSHROOM_PASTA_DISH)
	_check(s.served==2 and s.clean_plates==0 and s.awaiting_pickup==2,"two actual services consume finite plates")
	await _sushi_visit(&"returns")
	await _sushi_visit(&"sink")
	await _sushi_visit(&"sink",ceili(s.rules.wash_time*2*60)+10)
	_check(s.plates_washed==2 and s.clean_plates==2 and s.drained_plates==2,"actual two plates washed")
	await until(func():return duel.opponent_served==2,15,"actual opponent two services")
	_check(duel.opponent_score==s.score and s.food_burned==0 and s.food_discarded==0,"equal actual score and no waste before accelerated bell")
	print("PASTA LAN REAL END ", args[0], " elapsed ",s.elapsed," score ",s.score," opponent ",duel.opponent_score," wash ",s.plates_washed)
	# Both peers advance only the remaining closing bell by the same
	# fixed offset, after actual cooking, walking, score and wash checks.
	await until(func():return s.elapsed>=85.0,40,"synchronized short real test window")
	await until(func():return duel.opponent_score==305 and duel.score_bar.theirs.text=="305",2,"actual opponent scoreboard follows verified score")
	_check(s.elapsed<88 and s.score==305 and s.served==2 and s.missed==0 and s.food_burned==0 and s.clean_plates==2 and s.plates_washed==2 and duel.opponent_served==2 and duel.score_bar.gap.text==tr("Tied"),"real exact scoreboard before time advance")
	_check(duel.score_bar.mine_orders.text==tr("Served %d")%2 and duel.score_bar.rival_orders.text==tr("Served %d")%2,"visible both service counts")
	if failures!=0:quit(1);return
	var role:="host" if host else "guest"
	var marker:=barrier.path_join(role+".ok")
	var peer:=barrier.path_join(("guest" if host else "host")+".ok")
	var text:="305/2/0/2/2/tied"
	_check(not FileAccess.file_exists(marker),"fresh actual peer marker")
	var file:=FileAccess.open(marker+".tmp",FileAccess.WRITE)
	if file==null:quit(1);return
	file.store_string(text);file.close()
	_check(DirAccess.rename_absolute(marker+".tmp",marker)==OK,"atomic local score marker")
	await until(func():return FileAccess.file_exists(peer),3,"other peer verified actual score")
	_check(FileAccess.get_file_as_string(peer)==text and s.elapsed<90,"both exact scores before clock advance")
	if failures!=0:quit(1);return
	print("PASTA LAN BARRIER ",role," elapsed ",s.elapsed," score ",s.score," peer ",text)
	# Guest FINAL is only legal after the host's own deadline. The first
	# barrier proves scores, not clock ordering: explicitly advance the host
	# first so a faster guest cannot send an early FINAL that is discarded.
	var host_clock:=barrier.path_join("host_clock.ok")
	if host:
		duel.start_tick-=(300-85)*Engine.physics_ticks_per_second
		var clock_file:=FileAccess.open(host_clock+".tmp",FileAccess.WRITE)
		if clock_file==null:quit(1);return
		clock_file.store_string(str(duel.start_tick));clock_file.close()
		_check(DirAccess.rename_absolute(host_clock+".tmp",host_clock)==OK,"host closing clock advanced after both score markers")
	else:
		await until(func():return FileAccess.file_exists(host_clock),3,"host closing clock must advance first")
		duel.start_tick-=(300-85)*Engine.physics_ticks_per_second
	await until(func():return not duel._local_final.is_empty(),3,"actual final local stats generated")
	_check(Match.valid_stats(duel._local_final,s.rules),"legitimate accelerated final stats")
	print("PASTA LAN FINAL LOCAL ",role," stats ",JSON.stringify(Array(duel._local_final))," host peer ",JSON.stringify(Array(duel._peer_final)))
	if failures!=0:quit(1);return
	# A result may already have been processed while the diagnostic sampled.
	if duel.phase!=Duel.Phase.RESULTS:await game.lan.finished
	_check(duel.round_data.totals.size()==2*Match.Stat.COUNT and duel.round_data.winner()==0,"real draw result after accelerated bell")
	_check(duel.round_data.totals[Match.Stat.SERVED]==2 and duel.round_data.totals[Match.Stat.COUNT+Match.Stat.SERVED]==2,"both actual service tallies retained")
	_check(game.page is Duel.PanelPage and not FileAccess.file_exists(game.record_path),"actual versus result, no campaign record")
	print("PASTA LAN ACCELERATED RESULT ",args[0]," ",JSON.stringify(Array(duel.round_data.totals)))
	if host:game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(kitchen.state.served==0 and kitchen.state.clean_plates==2 and duel.opponent_score==0 and duel.opponent_served==0,"actual rematch resets both inventory and public score")
	# Both peers perform real movement and staging in the new round.
	s=kitchen.state
	await _sushi_visit(&"pasta");await _sushi_visit(&"stove")
	await _sushi_visit(&"pasta");await _sushi_visit(&"stove_2")
	await _sushi_visit(&"pasta")
	_check(s.held_item(1)==State.Item.PASTA and not s.can_use(1,&"stove") and not s.can_use(1,&"stove_2") and s.resolve_hand(1,&"bench")==State.HandAction.SURFACE_PLACE,"actual blocked third pasta and legal bench")
	var panel:Control=game.hud.bottom.get_node("Feedback")
	_check(panel.visible and panel.get_node("Coach").text.contains(tr("Stage item · free hands")),"actual blocked pasta HUD feedback")
	await _sushi_visit(&"bench")
	_check(s.held_item(1)==State.Item.EMPTY and s.slots[&"bench"].item==State.Item.PASTA,"actual staged pasta preserved")
	await until(func():return s.slots[&"stove"].item==State.Item.PASTA_READY,20,"real boiled pasta")
	await _sushi_visit(&"plates");await _sushi_visit(&"stove")
	await _sushi_visit(&"bench_2");await _sushi_visit(&"bench")
	_check(s.held_item(1)==State.Item.PASTA and s.can_use(1,&"stove") and panel.visible and panel.get_node("Coach").text.contains(tr("Boil pasta")),"same staged portion now legal, ready cue")
	await _sushi_visit(&"stove")
	_check(s.slots[&"stove"].item==State.Item.PASTA_RAW and s.slots[&"bench"].item==State.Item.EMPTY,"same staged dry portion cooking")
	print("PASTA LAN STAGING ",role," elapsed ",s.elapsed)
	var stage_marker:=barrier.path_join(role+"-stage.ok")
	var stage_peer:=barrier.path_join(("guest" if host else "host")+"-stage.ok")
	var stage_file:=FileAccess.open(stage_marker+".tmp",FileAccess.WRITE)
	if stage_file==null:quit(1);return
	stage_file.store_string("PASS");stage_file.close()
	_check(DirAccess.rename_absolute(stage_marker+".tmp",stage_marker)==OK,"atomic staging marker")
	await until(func():return FileAccess.file_exists(stage_peer),10,"both actual rematch staging verified")
	_check(FileAccess.get_file_as_string(stage_peer)=="PASS","peer actual staging marker")
	if failures!=0:quit(1);return
	if not host:
		await create_timer(.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner()==1 and duel.round_data.forfeited==2,"actual guest forfeit")
	await create_timer(.5).timeout
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		await create_timer(.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner()==2 and duel.round_data.forfeited==1,"actual host forfeit")
	if host:_check(game.lan.switch_mode(&"arena"),"return to arena district")
	await until(func():return game.lan.mode_id==&"arena" and game.page is Game.MapPage and game.page.district==&"arena" and not game._flying and not game._preparing,15,"actual arena map returned")
	if host:_check(game.page.selected==8,"same ninth flag retained")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	print("PASTA LAN ",args[0]," failures ",failures)
	quit(int(failures>0))
