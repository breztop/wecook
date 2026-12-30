extends "res://tests/world20_lan_flow.gd"
const State:=Game.Kitchen.State
const RAW:=[Item.LOBSTER_RAW,Item.CLAM_RAW,Item.SCALLOP_RAW,Item.CUT_SQUID]
const DISH:=[Item.STEAMED_LOBSTER_DISH,Item.CLAM_SOUP_DISH,Item.GARLIC_SCALLOPS_DISH,Item.GRILLED_SQUID_DISH]
const HOT:=[&"steam",&"soup",&"grill",&"grill_2"]
const HOT_X:=[-.59,.59,1.77,2.95]
func walk(x:float,z:float)->bool:
	return await move_rel(motion,Vector3(x,.001,z),6500)
func target(id:StringName,x:float,z:float)->bool:
	return await focus(motion,id,Vector3(x,.001,z))
func first_bridge(to_center:bool)->bool:
	var a:float=-2.95 if to_center else -.59;var b:float=-.59 if to_center else -2.95
	var held:=room.state.held_item(actor)
	if not await walk(a,-.59) or room.state.held_item(actor)!=held:return false
	var ok:=await walk(b,-.59)
	return ok and not room.fallen(actor) and room.state.held_item(actor)==held
func second_bridge(to_right:bool)->bool:
	var a:float=2.95 if to_right else 5.31;var b:float=5.31 if to_right else 2.95
	var held:=room.state.held_item(actor)
	if not await walk(a,.59) or room.state.held_item(actor)!=held:return false
	var ok:=await walk(b,.59)
	return ok and not room.fallen(actor) and room.state.held_item(actor)==held
func prepare(recipe:int)->bool:
	if recipe<=1:
		var x:float=-7.08 if recipe==0 else -4.72
		if not await walk(-2.95,-.59) or not await target(&"catch_lobster" if recipe==0 else &"catch_clam",x,-.59):return false
		await action()
		var dirty:=Item.DIRTY_LOBSTER if recipe==0 else Item.DIRTY_CLAM
		if not await until_done(func():return room.state.held_item(actor)==dirty):return false
		if not await walk(-2.95,-.59) or not await target(&"rinse",-2.95,-1.77):return false
		await action()
		if not await until_done(func():return room.state.slots[&"rinse"].item==dirty):return false
		await action(State.RINSE_TIME+.2)
		if not await until_done(func():return room.state.slots[&"rinse"].item==RAW[recipe]):return false
		await action()
	elif recipe==2:
		if not await walk(-5.31,-.59) or not await target(&"scallop",-5.31,-.59):return false
		await action()
	elif recipe==3:
		if not await walk(-7.67,-.59) or not await target(&"squid",-7.67,-.59):return false
		await action()
		if not await until_done(func():return room.state.held_item(actor)==Item.SQUID_RAW):return false
		if not await walk(-6.49,-.59) or not await walk(-6.49,1.77) or not await target(&"prep",-6.49,1.77):return false
		await action(room.state.rules.chop_time+.2)
		if not await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_SQUID):return false
		await action()
		if not await until_done(func():return room.state.held_item(actor)==Item.CUT_SQUID):return false
		# The lower prep bay ends before the eastward bridge. Going
		# diagonally across the genuine water notch loses the squid.
		if not await walk(-6.49,-.59) or room.state.held_item(actor)!=Item.CUT_SQUID:return false
	return await until_done(func():return room.state.held_item(actor)==RAW[recipe])
func host_flow()->void:
	for recipe in 4:
		check(await prepare(recipe),"P1 actual raw prepared %d"%recipe)
		check(await until_done(func():return room.state.served>=recipe and room.state.slots[&"bench_4"].item==Item.EMPTY,18000),"prior dish served and staging clear")
		check(await first_bridge(true),"P1 actual first bridge with food")
		check(await target(&"bench_4",-.59,.59),"P1 actual hot-zone handoff table")
		for attempt in 3:
			if room.state.slots[&"bench_4"].item==RAW[recipe]:break
			print("HOT LAN stage attempt ",recipe," focus ",room.focused.get(actor)," held ",room.state.held_item(actor)," slot ",room.state.slots[&"bench_4"].item," legal ",room.state.can_use(actor,&"bench_4"))
			if room.state.held_item(actor)!=RAW[recipe]:break
			if not await target(&"bench_4",-.59,.59):break
			await action(.16)
			if await until_done(func():return room.state.slots[&"bench_4"].item==RAW[recipe],550):break
		check(room.state.slots[&"bench_4"].item==RAW[recipe],"P1 real staged seafood")
		check(await first_bridge(false),"P1 returns over bridge")
		print("HOT LAN staged ",recipe," elapsed ",room.state.elapsed)
func guest_flow()->void:
	for recipe in 4:
		check(await until_done(func():return room.state.slots[&"bench_4"].item==RAW[recipe] and room.cooks[1].position.x< -1.77,31000),"P2 waits genuine handoff")
		if recipe>0:check(await second_bridge(false),"P2 returns service bridge")
		check(await walk(.59,.59) and await target(&"bench_4",-.59,.59),"P2 actual handoff approach")
		await action()
		check(await until_done(func():return room.state.held_item(actor)==RAW[recipe]),"P2 takes correct staged food")
		check(await walk(.59,-1.77) and await target(HOT[recipe],HOT_X[recipe],-2.95),"P2 real cooker approach %d"%recipe)
		await action()
		check(await until_done(func():return room.state.slots[HOT[recipe]].item==RAW[recipe]),"actual loaded cooker")
		check(await walk(.59,-1.77) and await target(&"plates",1.77,.59),"P2 approaches relocated plate rack")
		await action()
		check(await until_done(func():return room.state.held_item(actor)==Item.PLATE),"P2 finite plate")
		check(await until_done(func():return room.state.slots[HOT[recipe]].item==State.COOKED[RAW[recipe]],12000),"actual heat completion")
		check(await walk(.59,-1.77) and await target(HOT[recipe],HOT_X[recipe],-2.95),"P2 plates from real cooker")
		await action()
		check(await until_done(func():return room.state.held_item(actor)==DISH[recipe]),"P2 exact plated dish")
		check(await walk(.59,-1.77) and await walk(2.95,.59) and await second_bridge(true),"P2 real bridge with plated dish")
		check(await walk(8.85,.59) and await target(&"hatch",8.85,.59),"P2 actual serving hatch")
		await action()
		check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.served==recipe+1 and room.state.clean_plates==4),"P2 serves and original plate returns")
		print("HOT LAN served ",recipe," elapsed ",room.state.elapsed," stock ",room.state.clean_plates)
func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:
		game.campaign.all_levels=true;game.campaign.last=22;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	check(game.page.progress.stars.size()==47,"actual campaign sync")
	if host:game.page.park(Order.stop_for_id(22));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual round starts");quit(1);return
	room=game.kitchen;motion=room.motion
	check(game._level_index==22 and room.networked and room.state.rules.duration==180 and room.stations.size()==21,"actual display26")
	check(room.follow_actor==actor and room.state.rules.auto_plates,"original auto plates")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==4 and room.state.clean_plates==4,75000),"both real four served")
	check(room.state.plates_washed==0 and room.state.awaiting_pickup==0,"original auto plate count")
	print("HOT LAN ",args[0]," served ",room.state.served," clean ",room.state.clean_plates," elapsed ",room.state.elapsed)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(22),"actual return to display26")
	print("HOT LAN ",args[0],": ",failures," failures")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await process_frame;await create_timer(1.0).timeout;quit(int(failures>0))
