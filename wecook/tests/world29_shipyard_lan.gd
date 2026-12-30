extends "res://tests/world28_reef_lan.gd"
const SHIP_RAW:=[Item.LOBSTER_RAW,Item.CUT_SHRIMP]
const SHIP_DISH:=[Item.STEAMED_LOBSTER_DISH,Item.SHRIMP_PLATE]

func ingress(recipe:int)->bool:
	var pool:=&"catchlobster" if recipe==0 else &"catchshrimp"
	var dirty:=Item.DIRTY_LOBSTER if recipe==0 else Item.DIRTY_SHRIMP
	var cell:=Vector2i(-11,-5) if recipe==0 else Vector2i(-11,1)
	if not await take(pool,cell,dirty):return false
	if not await target(&"rinse",Vector2i(-8,-4)):return false
	await action()
	if not await until_done(func():return room.state.slots[&"rinse"].item==dirty):return false
	await action(State.RINSE_TIME+.35)
	var cleaned:=Item.LOBSTER_RAW if recipe==0 else Item.SHRIMP
	if not await until_done(func():return room.state.slots[&"rinse"].item==cleaned):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==cleaned):return false
	if recipe==1:
		if not await target(&"prep2",Vector2i(-10,5)):return false
		await action(room.state.rules.chop_time+.35)
		if not await until_done(func():return room.state.slots[&"prep2"].item==Item.CUT_SHRIMP):return false
		await action()
	return await until_done(func():return room.state.held_item(actor)==SHIP_RAW[recipe])

func host_flow()->void:
	for r in 2:
		var table:=&"socketa" if r==0 else &"socketc"
		var cell:=Vector2i(-3,-4) if r==0 else Vector2i(1,4)
		check(await until_done(func():return room.state.served>=r and room.state.slots[table].item==Item.EMPTY,60000),"prior meal and handoff clear")
		check(await ingress(r),"host actual catch rinse and prepare")
		check(await target(table,cell),"host original crossing and socket")
		await action()
		check(await until_done(func():return room.state.slots[table].item==SHIP_RAW[r]),"original shared handoff placed")
		check(await go(Vector2i(-11,3)),"host walks clear of center and returns original deck")
		print("SHIPYARD LAN stage ",r," elapsed ",room.state.elapsed)

func guest_flow()->void:
	for r in 2:
		var table:=&"socketa" if r==0 else &"socketc"
		var cell:=Vector2i(-3,-4) if r==0 else Vector2i(1,4)
		check(await until_done(func():return room.state.slots[table].item==SHIP_RAW[r] and room.cooks[1].position.x<-4.72,60000),"host real staged ingredient")
		check(await take(table,cell,SHIP_RAW[r]),"guest real shared handoff")
		if r==0:
			check(await target(&"steam",Vector2i(7,-4)),"guest reaches original steam")
			await action()
			check(await until_done(func():return room.state.slots[&"steam"].item==Item.LOBSTER_RAW),"actual lobster loaded")
			check(await take(&"plates",Vector2i(13,-4),Item.PLATE),"guest actual starter plate")
			check(await until_done(func():return room.state.slots[&"steam"].item==Item.HOT_STEAMED_LOBSTER,15000),"real steam completed")
			check(await take(&"steam",Vector2i(7,-4),SHIP_DISH[0]),"real hot lobster plated")
		else:
			check(await take(&"plates",Vector2i(13,-4),SHIP_DISH[1]),"real shrimp sashimi plated")
		check(await until_done(func():return room.state.matching_order(SHIP_DISH[r])>=0,30000),"original actual released order")
		check(await target(&"hatch" if r==0 else &"hatch2",Vector2i(11,-2) if r==0 else Vector2i(11,1)),"actual original service")
		await action()
		check(await until_done(func():return room.state.served==r+1 and room.state.held_item(actor)==Item.EMPTY),"real matching served")
		print("SHIPYARD LAN serve ",r," elapsed ",room.state.elapsed)
	check(await target(&"returns",Vector2i(8,4)),"true return counter")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.DIRTY_PLATES and room.state.dirty_hands[actor]==2),"two actual collected dirty")
	check(await target(&"sink",Vector2i(11,4)),"actual wash basin")
	await action()
	check(await until_done(func():return room.state.in_sink==2),"two dirty inserted")
	await action(room.state.rules.wash_time*2+.4)
	check(await until_done(func():return room.state.clean_plates==4 and room.state.in_sink==0 and room.state.drained_plates==2),"real washed plate destination")

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=25;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(25));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	check(game._level_index==25 and room.stations.size()==21 and room.state.rules.duration==360 and not room.state.rules.auto_plates and room.networked,"actual display29")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==2 and room.state.clean_plates==4 and room.state.plates_washed==2,90000),"both actual two meals and washes")
	print("SHIPYARD LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," clean=",room.state.clean_plates," drain=",room.state.drained_plates," elapsed=",room.state.elapsed)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(25),"actual return flag29")
	print("SHIPYARD LAN ",args[0]," failures ",failures)
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await create_timer(1.).timeout;quit(int(failures>0))
