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
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	game.record_path="user://pasta_duel_test.cfg"
	root.add_child(game)
	var watchdog:=create_timer(145)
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
	duel.start_tick-=(300-85)*Engine.physics_ticks_per_second
	await game.lan.finished
	_check(duel.round_data.totals.size()==2*Match.Stat.COUNT and duel.round_data.winner()==0,"real draw result after accelerated bell")
	_check(duel.round_data.totals[Match.Stat.SERVED]==2 and duel.round_data.totals[Match.Stat.COUNT+Match.Stat.SERVED]==2,"both actual service tallies retained")
	_check(game.page is Duel.PanelPage and not FileAccess.file_exists(game.record_path),"actual versus result, no campaign record")
	print("PASTA LAN ACCELERATED RESULT ",args[0]," ",JSON.stringify(Array(duel.round_data.totals)))
	game.lan.close()
	await create_timer(.3).timeout
	game.queue_free();await process_frame
	print("PASTA LAN ",args[0]," failures ",failures)
	quit(int(failures>0))
