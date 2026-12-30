extends "res://tests/world28_reef_lan.gd"
func build_safe()->void:
	safe.clear()
	for x in range(-33,34):
		for z in range(-23,24):
			var p:=at(Vector2i(x,z))
			if not room.flight._clear(p):continue
			var ok:=true
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not motion.support(p+d):ok=false
			if ok:safe[Vector2i(x,z)]=true
func auto_target(id:StringName)->bool:
	build_safe()
	var st=room.stations[id]
	var candidates:Array=[]
	for cell in safe:
		var p:=at(cell)
		if st.horizontal_offset(p).length()<=room.REACH-.08 and p.distance_to(room.cooks[3-actor].position)>.76:candidates.append(cell)
	candidates.sort_custom(func(a,b):return at(a).distance_to(room.cooks[actor].position)<at(b).distance_to(room.cooks[actor].position))
	for cell in candidates:
		if await target(id,cell):return true
	print("FINALE TARGET FAILED ",actor," ",id," at ",room.cooks[actor].position)
	return false
func auto_take(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==item)
func auto_place(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action()
	return await until_done(func():return room.state.slots[id].item==item and room.state.held_item(actor)==Item.EMPTY)
func auto_rinse(id:StringName,dirty:int,clean:int)->bool:
	if not await auto_place(id,dirty):return false
	await action(State.RINSE_TIME+.4)
	if not await until_done(func():return room.state.slots[id].item==clean):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==clean)
func auto_cut(id:StringName,cut:int)->bool:
	if not await auto_target(id):return false
	await action(room.state.rules.chop_time+.4)
	if not await until_done(func():return room.state.slots[id].item==cut):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==cut)
func auto_wash(n:int,sink:StringName=&"wash1",drain:StringName=&"drain")->bool:
	var before:int=room.state.slots[drain].stack
	if not await auto_take(&"returns",Item.DIRTY_PLATES):return false
	if room.state.dirty_hands[actor]!=n:return false
	if not await auto_target(sink):return false
	await action()
	if not await until_done(func():return room.state.in_sink==n):return false
	await action(room.state.rules.wash_time*n+.5)
	return await until_done(func():return room.state.clean_plates==6 and room.state.in_sink==0 and room.state.slots[drain].stack==before+n)
func host_flow()->void:
	check(await auto_take(&"beachfisha",Item.DIRTY_FISH),"real old beach fish")
	check(room.cooks[actor].position.x < -16.0,"host authority reaches original outer beach")
	print("FINALE LAN HOST outer actual ",room.cooks[actor].position," elapsed ",room.state.elapsed)
	check(await auto_rinse(&"rinse1",Item.DIRTY_FISH,Item.FISH),"real fish rinsed")
	check(await auto_cut(&"cut1",Item.CUT_FISH),"real fish cut")
	check(await auto_take(&"plates1",Item.FISH_PLATE),"real sashimi plated")
	check(await auto_target(&"serve1"),"real first service")
	await action()
	check(await until_done(func():return room.state.served==1),"first menu dish served")
	check(await auto_wash(1),"first real wash")
	print("FINALE LAN HOST first serve/wash ",room.state.elapsed," physical drains ",room.state.slots[&"drain"].stack,"/",room.state.slots[&"drain_second"].stack)
	check(await go(Vector2i(0,-10)),"host stays in old central kitchen")
	check(await until_done(func():return room.state.elapsed>=182.4,220000),"actual clock naturally crosses transition")
	print("FINALE LAN HOST crossed actual time ",room.state.elapsed," guest ",room.cooks[2].position)
	check(room.state.orders.any(func(t):return room.state.rules.recipes.find(t.recipe) in [4,5,6]),"host second menu")
	check(room.state.slots[&"pooltransfer3"].item==Item.DIRTY_SHRIMP and room.state.slots[&"docktransfer3"].item==Item.EMPTY,"host true transferred table content")
	check(await auto_take(&"rice",Item.RICE),"host obtains real rice")
	check(await auto_target(&"ricecook1"),"host real rice stove")
	await action()
	check(await until_done(func():return room.state.slots[&"ricecook1"].item==Item.POT_RAW),"real rice cooking")
	check(await until_done(func():return room.state.slots[&"preptransfer2"].item==Item.CUT_SHRIMP,65000),"guest real shared cut shrimp")
	check(await auto_take(&"preptransfer2",Item.CUT_SHRIMP),"host receives guest food")
	check(await auto_take(&"plates1",Item.SHRIMP_PLATE),"host plates actual shrimp")
	check(await auto_take(&"ricecook1",Item.SHRIMP_SUSHI_DISH),"actual completed sushi")
	check(await until_done(func():return room.state.matching_order(Item.SHRIMP_SUSHI_DISH)>=0,30000),"actual released new menu order")
	check(await auto_target(&"serve1"),"real second service")
	await action()
	check(await until_done(func():return room.state.served==2),"second menu dish served")
	print("FINALE LAN HOST second served ",room.state.elapsed)
	check(await go(Vector2i(-6,12)),"host clears guest wash aisle")
	check(await until_done(func():return room.state.plates_washed==2 and room.state.slots[&"drain_second"].stack==1,65000),"guest actual second paired wash observed")
func guest_flow()->void:
	check(await until_done(func():return room.state.served>=1,80000),"wait until host old beach role clear")
	check(await auto_take(&"beachshrimpa",Item.DIRTY_SHRIMP),"guest actual shrimp capture")
	check(await auto_place(&"docktransfer3",Item.DIRTY_SHRIMP),"guest real old transfer counter")
	check(await auto_take(&"beachshrimpc",Item.DIRTY_SHRIMP),"guest actual carried ingredient")
	check(await go(Vector2i(-24,-12)),"guest waits at real left beach")
	print("FINALE LAN GUEST waits with actual ingredient ",room.state.elapsed," at ",room.cooks[actor].position)
	check(await until_done(func():return room.state.elapsed>=182.4,200000),"guest actual phase shift clock")
	check(room.cooks[2].position.x>9 and room.state.held_item(2)==Item.DIRTY_SHRIMP,"guest auto migration and held item preserved")
	print("FINALE LAN GUEST actual relocated ",room.state.elapsed," at ",room.cooks[actor].position," held ",room.state.held_item(2))
	check(room.state.slots[&"pooltransfer3"].item==Item.DIRTY_SHRIMP and room.state.slots[&"docktransfer3"].item==Item.EMPTY,"guest actual migrated shared table state")
	check(not room.stations[&"beachshrimpa"].visible and room.stations[&"catchshrimp"].visible,"guest matches new scenery")
	check(await auto_rinse(&"rinse2",Item.DIRTY_SHRIMP,Item.SHRIMP),"guest actual rinse after phase")
	check(await auto_cut(&"cut2",Item.CUT_SHRIMP),"guest actual chopped shrimp")
	check(await auto_place(&"preptransfer2",Item.CUT_SHRIMP),"guest actual second phase handoff")
	print("FINALE LAN GUEST actual handoff ",room.state.elapsed)
	check(await go(Vector2i(24,12)),"guest clears route onto incoming pool")
	check(await until_done(func():return room.state.served==2,75000),"guest sees second actual menu dish")
	check(await auto_wash(1,&"wash2",&"drain_second"),"guest real second physical sink wash")
	print("FINALE LAN GUEST second washed ",room.state.elapsed," physical drains ",room.state.slots[&"drain"].stack,"/",room.state.slots[&"drain_second"].stack)
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=27;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(27));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	check(game._level_index==27 and room.state.rules.duration==600 and room.state.rules.plate_stock==6 and room.networked,"actual display31")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==2 and room.state.clean_plates==6 and room.state.plates_washed==2,110000),"both actual two phase meals and two washes")
	print("FINALE LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," clean=",room.state.clean_plates," elapsed=",room.state.elapsed," failure count=",failures)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(27),"actual return flag31")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await create_timer(1.).timeout;quit(int(failures>0))
