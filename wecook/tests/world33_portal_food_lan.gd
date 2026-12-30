extends "res://tests/world28_reef_lan.gd"
func build_safe()->void:
	safe.clear()
	for x in range(-16,17):
		for z in range(-8,9):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not motion.support(p+d):ok=false
			for gate in motion.portals:
				if p.distance_to(gate)<.60:ok=false
			if ok:safe[Vector2i(x,z)]=true
func warp_crossing(right:bool)->bool:
	if (room.cooks[actor].position.x>0)==right:return true
	build_safe()
	var use_b:=right and actor==2
	if not await super.go(Vector2i(-5,3) if use_b else Vector2i(-7,-3) if right else Vector2i(7,-3)):return false
	Input.action_press("move_right" if use_b else "move_forward" if right else "move_left")
	var ok:=await until_done(func():return (room.cooks[actor].position.x>0)==right)
	stop_input();return ok
func go(cell:Vector2i)->bool:
	if not await warp_crossing(cell.x>0):return false
	build_safe();return await super.go(cell)
func auto_target(id:StringName)->bool:
	if not await warp_crossing(room.stations[id].position.x>0):return false
	build_safe();var st=room.stations[id];var candidates:Array=[]
	for cell in safe:
		var p:=at(cell)
		if st.horizontal_offset(p).length()<=room.REACH-.05 and p.distance_to(room.cooks[3-actor].position)>.76:candidates.append(cell)
	candidates.sort_custom(func(a,b):return at(a).distance_to(room.cooks[actor].position)<at(b).distance_to(room.cooks[actor].position))
	for cell in candidates:
		if await target(id,cell):return true
	return false
func auto_take(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action();return await until_done(func():return room.state.held_item(actor)==item)
func auto_place(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action();return await until_done(func():return room.state.slots[id].item==item and room.state.held_item(actor)==Item.EMPTY)
func host_flow()->void:
	for i in 2:
		check(await until_done(func():return room.state.plates_washed>=i and (i==0 or room.cooks[2].position.x>1.0),50000),"prior plate returned")
		check(await auto_take(&"pasta",Item.PASTA),"actual uncooked pasta")
		check(await auto_place(&"stove",Item.PASTA_RAW),"actual left boiling pot")
		check(await auto_take(&"tomato" if i==0 else &"beef",Item.TOMATO if i==0 else Item.BEEF),"real left topping")
		check(await auto_target(&"prep"),"actual left board")
		await action(room.state.rules.chop_time+.35)
		var cut:=Item.CUT_TOMATO if i==0 else Item.CUT_BEEF
		check(await until_done(func():return room.state.slots[&"prep"].item==cut),"actual chop")
		await action();check(await until_done(func():return room.state.held_item(actor)==cut),"actual cut held")
		check(await auto_place(&"work_3",cut),"actual portal carry and right shared table")
		check(await go(Vector2i(-11,1)),"host clears left gate")
		if failures>0:return
func guest_flow()->void:
	for i in 2:
		var cut:=Item.CUT_TOMATO if i==0 else Item.CUT_BEEF
		var dish:=Item.TOMATO_PASTA_DISH if i==0 else Item.BEEF_PASTA_DISH
		check(await until_done(func():return room.state.slots[&"work_3"].item==cut and room.cooks[1].position.x<0,60000),"actual host handoff")
		check(await auto_take(&"work_3",cut),"guest actual ingredient")
		check(await auto_target(&"pan"),"actual right pan");await action()
		check(await until_done(func():return room.state.slots[&"pan"].item in [Item.PAN_TOMATO,Item.PAN_BEEF]),"actual sizzling topping")
		check(await auto_take(&"plates",Item.PLATE),"actual finite rack")
		check(await until_done(func():return room.state.slots[&"stove"].item==Item.PASTA_READY,15000),"actual cooked pasta")
		check(await auto_take(&"stove",Item.PASTA_DISH),"actual plate across A gate")
		check(await until_done(func():return room.state.slots[&"pan"].item==(Item.HOT_TOMATO if i==0 else Item.HOT_BEEF),15000),"actual topping ready")
		check(await auto_take(&"pan",dish),"actual plated completed dish returned through gate")
		check(await until_done(func():return room.state.matching_order(dish)>=0,30000),"actual matching ticket")
		check(await auto_target(&"hatch"),"actual service");await action()
		check(await until_done(func():return room.state.served==i+1),"actual service delivered")
		check(await auto_take(&"returns",Item.DIRTY_PLATES),"actual dirty stack")
		check(await auto_target(&"sink"),"actual dirty carry across portal");await action()
		check(await until_done(func():return room.state.in_sink==1),"actual dirty loaded")
		await action(room.state.rules.wash_time+.5)
		check(await until_done(func():return room.state.clean_plates==4 and room.state.plates_washed==i+1),"actual adjacent drain and four plates")
		print("WARP FOOD GUEST plate ",i+1," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed)
		check(await go(Vector2i(11,-1)),"guest clears right gate")
		if failures>0:return
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	create_timer(145).timeout.connect(func():push_error("warp food LAN watchdog");quit(1))
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=29;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(29));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;check(game._level_index==29 and room.networked,"formal display33")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==2 and room.state.plates_washed==2 and room.state.clean_plates==4,100000),"both two real meals two washes")
	if host:
		# Wait for the guest's real move out of the final portal after the
		# second wash, before host tears down the scene on both peers.
		check(await until_done(func():return room.cooks[2].position.distance_to(at(Vector2i(11,-1)))<.36,16000),"guest reaches real safe final point")
		await create_timer(.7).timeout
	print("WARP FOOD NET ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(29),"real return flag33")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;quit(int(failures>0))
