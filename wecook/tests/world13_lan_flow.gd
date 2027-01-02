extends "res://tests/world01_actual_lan.gd"
## Real keyboard and movement over the original timed bridge; all dinner
## and wash state comes from shared cooking, never assigned by the fixture.
func build_safe()->void:
	super.build_safe()
	for cell in safe.keys():
		if cell.x*(1 if actor==2 else -1)<3 or motion.support(at(cell))==null:safe.erase(cell)

func freight(item:int,deposit:bool)->bool:
	var side:=1 if actor==2 else -1
	build_safe()
	if not await go(Vector2i(side*3,-3)):return false
	if not await until_done(func():return room.stations[&"shuttle"].position.x*side>.50,12000):return false
	if not await focus(motion,&"shuttle",Vector3(side*1.77,.025,-1.77)):return false
	await action()
	return await until_done(func():return is_instance_valid(room) and room.state.held_item(actor)==(Item.EMPTY if deposit else item) and (room.state.slots[&"shuttle"].item==(item if deposit else Item.EMPTY) or (deposit and room.state.held_item(3-actor)==item)),4500)

func required(ok:bool,label:String)->bool:
	check(ok,label)
	if ok:print("MINE STEP ",actor," ",label," t=",room.state.elapsed)
	if not ok:quit(1)
	return ok

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(9,35000,true,150.0,"MINE LAN watchdog"):return
	check(room.networked and room.state.rules.duration==345 and room.state.rules.plate_stock==3,"actual level13")
	var bridge=motion.get_node("SouthBridge")
	check(bridge.signal_mesh.is_visible_in_tree(),"actual independent bridge bank markers")
	if host:
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.RICE,25000),"guest actually loaded rice"):return
		if not required(await freight(Item.RICE,false),"host receives real rice"):return
		if not required(await act_take(&"stove",Item.EMPTY),"host loads rice pot"):return
		if not required(await act_take(&"plates",Item.PLATE),"host picks real plate"):return
		if not required(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_READY,20000),"rice pot ready"):return
		if not required(await act_take(&"stove",Item.RICE_PLATE),"host plates rice"):return
		if not required(await act_take(&"wrap",Item.RICE_WRAP_DISH),"host combines wrap"):return
		if not required(await freight(Item.RICE_WRAP_DISH,true),"host stages rice wrap"):return
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.BEEF_WRAP_DISH,30000),"guest cooked real burrito"):return
		if not required(await freight(Item.BEEF_WRAP_DISH,false),"host receives real burrito"):return
		if not required(await act_take(&"hatch",Item.EMPTY),"host serves at west hatch"):return
		if not required(await until_done(func():return room.state.served==1 and room.state.score>0),"actual order served"):return
		if not required(await act_take(&"returns",Item.DIRTY_PLATES),"host takes dirty plate"):return
		if not required(await freight(Item.DIRTY_PLATES,true),"host sends dirty plate"):return
	else:
		if not required(await act_take(&"rice",Item.RICE),"guest actual east rice"):return
		if not required(await freight(Item.RICE,true),"guest sends rice"):return
		if not required(await act_take(&"beef",Item.BEEF),"guest actual beef"):return
		if not required(await auto_target(&"prep"),"guest reaches actual board"):return
		await action(room.state.rules.chop_time+.4)
		if not required(await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_BEEF),"actual chopped beef"):return
		await action()
		if not required(await until_done(func():return room.state.held_item(actor)==Item.CUT_BEEF),"guest takes chopped beef"):return
		# Do not heat until the wrap is arriving; the authored burn window is real.
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.RICE_WRAP_DISH,30000),"host actual rice wrap ready"):return
		if not required(await act_take(&"pan",Item.EMPTY),"guest loads beef pan"):return
		if not required(await freight(Item.RICE_WRAP_DISH,false),"guest receives rice wrap"):return
		if not required(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_BEEF,15000),"guest actual beef cooked"):return
		if not required(await act_take(&"pan",Item.BEEF_WRAP_DISH),"guest combines beef and wrap"):return
		if not required(await freight(Item.BEEF_WRAP_DISH,true),"guest sends actual dinner"):return
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.DIRTY_PLATES,30000),"actual returned dirty plate"):return
		if not required(await freight(Item.DIRTY_PLATES,false),"guest gets dirty plate"):return
		if not required(await act_take(&"sink",Item.EMPTY),"actual shared wash station"):return
		await action(room.state.rules.wash_time+.4)
	if not required(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0,25000),"both see actual dinner score/wash"):return
	print("MINE LAN ",args[0]," served=",room.state.served," score=",room.state.score," washed=",room.state.plates_washed," elapsed=",room.state.elapsed)
	var barrier:=args[2]
	if not required(storm_score_marker(barrier.path_join("mine-"+args[0])),"atomic marker"):return
	if host:
		if not required(await until_done(func():return FileAccess.file_exists(barrier.path_join("mine-guest")),10000),"guest actual score marker"):return
		var remote:=FileAccess.open(barrier.path_join("mine-guest"),FileAccess.READ)
		if not required(remote!=null and remote.get_length()==4 and remote.get_32()==room.state.score,"both exact real score"):return
		build_safe()
		if not required(await go(Vector2i(-4,8)),"host actual west bridge entry"):return
		if not required(await until_done(func():return bridge.bridge_phase(motion.clock)==0,18000),"wait for normal bridge opening"):return
		if not required(await move_rel(motion,Vector3(2.36,.025,4.72),5000) and not room.fallen(1),"host actual open bridge crossing"):return
	else:
		if not required(await until_done(func():return room.cooks[1].position.x>1.8,30000),"guest observes real crossing"):return
	check(room.motion.support(room.cooks[1].position)!=null,"host supported at arrival")
	if not required(storm_score_marker(barrier.path_join("cross-"+args[0])),"actual crossing barrier"):return
	if host:
		if not required(await until_done(func():return FileAccess.file_exists(barrier.path_join("cross-guest")),10000),"guest actual crossing ack"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not required(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result"):return
	await return_lan_map(9,.9)
	await close_lan_game(.9)
