extends "res://tests/world28_reef_lan.gd"
const TIDE_RAW:=[Item.CUT_CRAB,Item.DIRTY_LOBSTER,Item.DIRTY_CRAB]
const TIDE_DISH:=[Item.STEAMED_CRAB_DISH,Item.STEAMED_LOBSTER_DISH,Item.STEAMED_CRAB_DISH]
const TABLES:=[&"handoff2",&"handoff1",&"handoff2"]

func go(cell:Vector2i)->bool:
	# Recompute original whole-capsule and water clearance at each departure.
	safe.clear();build_safe()
	return await super.go(cell)

func place(id:StringName,cell:Vector2i,item:int)->bool:
	if not await target(id,cell):return false
	await action()
	return await until_done(func():return room.state.slots[id].item==item and room.state.held_item(actor)==Item.EMPTY)

func rinse(id:StringName,cell:Vector2i,dirty:int,clean:int)->bool:
	if not await target(id,cell):return false
	await action()
	if not await until_done(func():return room.state.slots[id].item==dirty):return false
	await action(State.RINSE_TIME+.35)
	if not await until_done(func():return room.state.slots[id].item==clean):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==clean)

func cut(id:StringName,cell:Vector2i)->bool:
	if not await target(id,cell):return false
	await action(room.state.rules.chop_time+.4)
	if not await until_done(func():return room.state.slots[id].item==Item.CUT_CRAB):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==Item.CUT_CRAB)

func guest_flow()->void:
	check(await take(&"crab_0",Vector2i(7,-4),Item.DIRTY_CRAB),"guest real initial exposed crab")
	check(await rinse(&"washseafood2",Vector2i(-1,4),Item.DIRTY_CRAB,Item.CRAB),"guest actual rinse")
	check(await cut(&"prep2",Vector2i(-3,4)),"guest cuts first crab")
	check(await place(&"handoff2",Vector2i(1,2),Item.CUT_CRAB),"guest first actual handoff")
	check(await go(Vector2i(5,0)),"guest original safe waiting position")
	# The next lobster opens only during the real receding tide.
	check(await until_done(func():return room.state.served>=1 and not room.stations[&"lobster_0"].submerged,60000),"real lobster window after first service")
	check(await take(&"lobster_0",Vector2i(10,-1),Item.DIRTY_LOBSTER),"guest actual lobster pickup after ebb")
	check(await place(&"handoff1",Vector2i(1,-2),Item.DIRTY_LOBSTER),"guest stages actual dirty lobster")
	check(await go(Vector2i(5,0)),"guest clears handoff")
	check(await until_done(func():return not room.stations[&"crab_2"].submerged and room.state.slots[&"lobster_0"].item==Item.EMPTY,30000),"same wet-time and actual depleted neighbor")
	check(await go(Vector2i(12,0)),"guest reaches exposed neighboring beach")
	check(await move_rel(motion,Vector3(7.85,.025,-.70),4000),"actual walk between non-solid catch sites")
	check(await move_rel(motion,Vector3(7.25,.025,-.70),4000),"actual left-facing walk beside depleted lobster")
	var cook=room.cooks[actor]
	check(room._can_reach(cook,&"lobster_0") and room._can_reach(cook,&"crab_2"),"both authored ranges on guest")
	print("TIDE LAN FOCUS guest ",room.target_for(cook)," pos ",cook.position," tide ",room.state.elapsed," empty ",room.state.slots[&"lobster_0"].item," live ",room.state.slots[&"crab_2"].item)
	check(room.target_for(cook)==&"crab_2" and room.state.can_use(actor,&"crab_2"),"live neighboring crab selected on actual guest state")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.DIRTY_CRAB),"host accepts real input to neighboring animal")
	check(await place(&"handoff2",Vector2i(1,2),Item.DIRTY_CRAB),"guest stages third actual crab")
	check(await go(Vector2i(5,0)),"guest safe shore")

func plate_wash(n:int)->bool:
	if not await target(&"returns",Vector2i(-13,4)):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.DIRTY_PLATES and room.state.dirty_hands[actor]==n):return false
	if not await target(&"sink",Vector2i(-10,4)):return false
	await action()
	if not await until_done(func():return room.state.in_sink==n):return false
	await action(room.state.rules.wash_time*n+.5)
	return await until_done(func():return room.state.clean_plates==2 and room.state.in_sink==0)

func host_flow()->void:
	for r in 3:
		var table:StringName=TABLES[r]
		check(await until_done(func():return room.state.slots[table].item==TIDE_RAW[r] and room.cooks[2].position.x>1.4,60000),"guest actual staged ingredient")
		check(await take(table,Vector2i(-3,1) if r!=1 else Vector2i(-3,-1),TIDE_RAW[r]),"host receives canonical ingredient")
		if r==1:check(await rinse(&"washseafood1",Vector2i(-1,-4),Item.DIRTY_LOBSTER,Item.LOBSTER_RAW),"host rinses actual lobster")
		if r==2:
			check(await rinse(&"washseafood1",Vector2i(-1,-4),Item.DIRTY_CRAB,Item.CRAB),"host rinses actual crab")
			check(await cut(&"prep1",Vector2i(-3,-4)),"host cuts real crab")
		var raw:=Item.LOBSTER_RAW if r==1 else Item.CUT_CRAB
		var hot:=Item.HOT_STEAMED_LOBSTER if r==1 else Item.HOT_STEAMED_CRAB
		check(await target(&"steam1",Vector2i(-11,-4)),"host actual shared steamer")
		await action()
		check(await until_done(func():return room.state.slots[&"steam1"].item==raw),"actual seafood cooking")
		check(await take(&"cleanplates" if r<2 else &"drain",Vector2i(-6,4) if r<2 else Vector2i(-12,4),Item.PLATE),"real finite/recycled plate")
		check(await until_done(func():return room.state.slots[&"steam1"].item==hot,15000),"real steam completion")
		check(await take(&"steam1",Vector2i(-11,-4),TIDE_DISH[r]),"actual plated dish")
		check(await until_done(func():return room.state.matching_order(TIDE_DISH[r])>=0,30000),"actual matching released ticket")
		check(await target(&"serve",Vector2i(-15,-4)),"actual original service")
		await action()
		check(await until_done(func():return room.state.served==r+1 and room.state.held_item(actor)==Item.EMPTY),"actual served")
		print("TIDE LAN SERVE ",r," elapsed ",room.state.elapsed)
		if r==1:check(await plate_wash(2),"two finite plates actually washed")
		if r==2:check(await plate_wash(1),"third recycled plate actually washed")

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=26;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(26));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	check(game._level_index==26 and room.stations.size()==27 and room.state.rules.duration==300 and room.state.rules.plate_stock==2 and not room.state.rules.auto_plates and room.networked,"actual display30")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==3 and room.state.clean_plates==2 and room.state.plates_washed==3,110000),"both actual three meals and washes")
	print("TIDE LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," clean=",room.state.clean_plates," drain=",room.state.drained_plates," elapsed=",room.state.elapsed)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(26),"actual return flag30")
	print("TIDE LAN ",args[0]," failures ",failures)
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await create_timer(1.).timeout;quit(int(failures>0))
