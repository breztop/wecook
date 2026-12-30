extends "res://tests/world20_lan_flow.gd"
const State:=Game.Kitchen.State

func walk(x:float,z:float)->bool:
	return await move_rel(motion,Vector3(x,.001,z),4800)

func station(id:StringName,x:float,z:float)->bool:
	# Actual central aisle then perpendicular station approach. Remain
	# clear of the other cook using the dedicated processing positions.
	var lane:float=-.74 if actor==1 else .74
	if not await walk(room.cooks[actor].position.x,lane):return false
	if not await walk(x,lane):return false
	return await focus(motion,id,Vector3(x,.001,z))

func actual_host_flow():
	check(await station(&"catch_crab",-5.31,-1.18),"actual crab catch pool approach")
	await action();check(await until_done(func():return room.state.held_item(1)==Item.DIRTY_CRAB),"actual dirty crab caught")
	check(await station(&"rinse",-1.18,-1.77),"real rinse, not dish sink")
	await action();check(await until_done(func():return room.state.slots[&"rinse"].item==Item.DIRTY_CRAB),"actual dirty crab loaded")
	await action(State.RINSE_TIME+.25)
	check(await until_done(func():return room.state.slots[&"rinse"].item==Item.CRAB),"real timed rinse")
	await action();check(await until_done(func():return room.state.held_item(1)==Item.CRAB),"actual clean crab taken")
	check(await station(&"prep_2",0,-1.77),"short new board approach")
	await action(room.state.rules.chop_time+.25)
	check(await until_done(func():return room.state.slots[&"prep_2"].item==Item.CUT_CRAB),"actual crab chopped")
	await action();check(await until_done(func():return room.state.held_item(1)==Item.CUT_CRAB),"actual cut crab")
	check(await station(&"steam",2.36,-1.77),"actual free first steamer")
	await action();check(await until_done(func():return room.state.slots[&"steam"].item==Item.CUT_CRAB),"actual crab steaming")
	check(await station(&"plates",1.18,-1.77),"actual finite plate rack")
	await action();check(await until_done(func():return room.state.held_item(1)==Item.PLATE),"actual clean plate")
	check(await walk(1.18,-.74),"clear shared rack")
	check(await until_done(func():return room.state.slots[&"steam"].item==Item.HOT_STEAMED_CRAB,15000),"real steamed crab ready")
	check(await station(&"steam",2.36,-1.77),"real crab steaming completion target")
	await action();check(await until_done(func():return room.state.held_item(1)==Item.STEAMED_CRAB_DISH),"real plated steamed crab")
	check(await station(&"hatch",4.72,-1.77),"actual serving hatch")
	await action();check(await until_done(func():return room.state.served>=1),"real crab served")
	check(await walk(4.72,-.74) and await walk(-5.90,-.74) and await walk(-5.90,.74),"host clears service and dish aisle")
	print("HARBOR LAN host crab served at ",room.state.elapsed)

func actual_guest_flow():
	check(await station(&"catch_lobster",-2.95,-1.18),"actual lobster catch pool approach")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.DIRTY_LOBSTER),"actual dirty lobster caught")
	check(await station(&"bench",0,1.77),"actual staged raw lobster while rinse busy")
	await action();check(await until_done(func():return room.state.slots[&"bench"].item==Item.DIRTY_LOBSTER),"real staged lobster")
	check(await until_done(func():return room.state.slots[&"rinse"].item==Item.EMPTY and (room.state.slots[&"steam"].item in [Item.CUT_CRAB,Item.HOT_STEAMED_CRAB] or room.state.served>0),18000),"guest observes actual first crab loaded and rinse released")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.DIRTY_LOBSTER),"real raw lobster recovered")
	check(await station(&"rinse",-1.18,-1.77),"actual guest rinse after crab")
	await action();check(await until_done(func():return room.state.slots[&"rinse"].item==Item.DIRTY_LOBSTER),"actual lobster rinse loaded")
	await action(State.RINSE_TIME+.25)
	check(await until_done(func():return room.state.slots[&"rinse"].item==Item.LOBSTER_RAW),"actual lobster clean")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.LOBSTER_RAW),"clean lobster skips cutting board")
	check(await station(&"steam_2",3.54,-1.77),"actual second steamer approach")
	await action();check(await until_done(func():return room.state.slots[&"steam_2"].item==Item.LOBSTER_RAW),"actual lobster steaming")
	check(await walk(3.54,.74),"guest clears steam aisle")
	check(await until_done(func():return (room.state.held_item(1)==Item.PLATE and room.cooks[1].position.x>1.75) or room.state.held_item(1)==Item.STEAMED_CRAB_DISH or room.state.served>=1,13000),"host actually cleared plate rack")
	check(await station(&"plates",1.18,-1.77),"guest actual plate rack")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.PLATE),"guest finite clean plate")
	check(await until_done(func():return room.state.slots[&"steam_2"].item==Item.HOT_STEAMED_LOBSTER,15000),"actual lobster done")
	check(await station(&"steam_2",3.54,-1.77),"actual second steamer plate target")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.STEAMED_LOBSTER_DISH),"actual plated steamed lobster")
	check(await station(&"hatch_end",5.90,-1.77),"actual second serving window")
	await action();check(await until_done(func():return room.state.served==2,8000),"actual both dishes served")
	check(await station(&"returns",4.72,1.77),"actual shared plate return")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.DIRTY_PLATES and room.state.dirty_hands[2]==2),"actual two dirty plate stack")
	check(await station(&"sink",3.54,1.77),"actual dish sink, not seafood rinse")
	await action(room.state.rules.wash_time*2+.25)
	if room.state.plates_washed<2:await action(room.state.rules.wash_time*2+.25)
	check(await until_done(func():return room.state.plates_washed==2),"actual two dishes washed")
	check(await station(&"drain",2.36,1.77),"new clear actual drain approach")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.PLATE),"actual washed plate recovered")
	check(await station(&"plates",1.18,-1.77),"actual plate returned to rack")
	await action();check(await until_done(func():return room.state.held_item(2)==Item.EMPTY and room.state.clean_plates==4),"all four plates conserved")
	print("HARBOR LAN guest lobster + two washes ",room.state.elapsed)

func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:
		game.campaign.all_levels=true;game.campaign.last=20;game.page.host.pressed.emit()
	else:
		game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	check(game.page.progress.stars.size()==47,"actual campaign sync")
	if host:
		game.page.park(Order.stop_for_id(20));await create_timer(.4).timeout
		game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual round starts");quit(1);return
	room=game.kitchen;motion=room.motion
	check(game._level_index==20 and room.networked and room.state.rules.duration==180 and room.stations.size()==18,"actual displayed24")
	check(room.follow_actor==actor and room.stations[&"drain"].position.distance_to(room.stations[&"bench_4"].position)>1.17,"independent camera and separated drain")
	if host:await actual_host_flow()
	else:await actual_guest_flow()
	check(await until_done(func():return room.state.plates_washed==2 and room.state.clean_plates==4 and room.state.drained_plates==1 and room.state.held_item(2)==Item.EMPTY,55000),"both peers actual washed inventory restored")
	check(room.state.served==2 and room.state.drained_plates==1,"served two and one clean plate in fixed drain")
	print("HARBOR LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," timer ",room.state.elapsed)
	if host:
		await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(20),"actual return to display24")
	print("HARBOR LAN ",args[0],": ",failures," failures")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await process_frame;await create_timer(1.0).timeout
	quit(int(failures>0))
