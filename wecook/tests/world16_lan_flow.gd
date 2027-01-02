extends "res://tests/world01_actual_lan.gd"
var ferry:Node3D
var phases:Dictionary={}
var bad_phases:=0
func needed(ok:bool,label:String)->bool:
	check(ok,label)
	if ok:print("PIZZA STEP ",actor," ",label," t=",room.state.elapsed)
	else:quit(1)
	return ok

func build_safe()->void:
	super.build_safe()
	for c in safe.keys():
		if motion.support(at(c))==null or motion.support(at(c))==ferry:safe.erase(c)

func sample_phase()->void:
	if not is_instance_valid(room) or not game.lan._round_live:return
	var p:int=ferry.dock_state
	if phases.has(p):return
	# Record actual phase, dock lamps and portal shader independently.
	var ok:=ferry.position.distance_to(ferry.home+ferry.offset(motion.clock))<.002
	ok=ok and room.stations[&"ferry_north"].position.distance_to(ferry.position+Vector3(-.59,0,-1.18))<.002
	ok=ok and room.stations[&"ferry_south"].position.distance_to(ferry.position+Vector3(.59,0,1.18))<.002
	ok=ok and p==ferry.dock_phase(motion.clock)
	var active:=int(motion.clock/9.2)%2
	ok=ok and motion.fields[active].get_shader_parameter("incoming") and not motion.fields[1-active].get_shader_parameter("incoming")
	for field in motion.fields:
		ok=ok and absf(float(field.get_shader_parameter("switch_in"))-motion.portal_remaining(motion.clock))<.001
	game._refresh_hud()
	var hint:String=room.phase_tip()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	ok=ok and (hint.is_empty() or panel.visible and panel.get_node("Text").text==hint)
	if not ok:
		bad_phases+=1
		print("PIZZA invalid phase ",p," at ",room.state.elapsed," clock ",motion.clock," hint ",hint)
	phases[p]=room.state.elapsed

func stable_act(id:StringName,expected:int)->bool:
	for attempt in 3:
		if not await auto_target(id):continue
		var before:=room.state.held_item(actor)
		var n:=0
		while n<4:
			await physics_frame
			if room.target_for(room.cooks[actor])!=id:break
			n+=1
		if n!=4:continue
		await action()
		if await until_done(func():return room.state.held_item(actor)==expected,1800):return true
		if room.state.held_item(actor)!=before:return false
	return false

func source_handoff(stock:StringName,raw:int,z:float)->bool:
	if not await stable_act(stock,raw):return false
	build_safe()
	if not await go(Vector2i(-15,roundi(z/.59))):return false
	if not await move_rel(motion,Vector3(-8.72,.025,z),2200):return false
	Input.action_press("move_right");await create_timer(.055).timeout;stop_input()
	var aim=room.flight.aim_path(actor,Vector2.RIGHT)
	print("PIZZA THROW ",stock," origin=",room.cooks[actor].position," aim=",aim.target," station=",aim.station)
	if not aim.valid or aim.target.x<-5.31 or aim.target.x>1.77:return false
	Input.action_press("throw_food");await create_timer(.14).timeout;Input.action_release("throw_food")
	return await until_done(func():return room.state.held_item(actor)==Item.EMPTY,3500)

func receive(raw:int)->bool:
	for i in 3:
		if room.state.held_item(actor)==raw:return true
		if not await until_done(func():return room.state.held_item(actor)==raw or room.flight.food.parcels.values().any(func(p):return p.item==raw),25000):return false
		if room.state.held_item(actor)==raw:return true
		var p
		for info in room.flight.food.parcels.values():
			if info.item==raw:p=info;break
		if p==null:continue
		var spot:Vector3=p.target
		if p.station!=&"":
			if not await until_done(func():return room.state.slots[p.station].item==raw,3000):continue
			return await stable_act(p.station,raw)
		build_safe()
		var c:=cell_near(spot)
		if not await go(c):return false
		if not await move_rel(motion,spot.slide(Vector3.UP)+Vector3.UP*.025,1800):return false
		await until_done(func():return room.flight.nearby(actor)!=0,2500)
		await action()
		if await until_done(func():return room.state.held_item(actor)==raw,2000):return true
	return false

func chop_to_tray(cut:int)->bool:
	if not await auto_target(&"prep"):return false
	await action(room.state.rules.chop_time+.45)
	if not await until_done(func():return room.state.slots[&"prep"].item==cut,3500):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==cut):return false
	return await stable_act(&"tray",Item.EMPTY)

func cross_ferry(to_bakehouse:bool)->bool:
	var shore:=Vector3(1.18 if to_bakehouse else 8.26,.025,1.18)
	var dest:=Vector3(8.26 if to_bakehouse else 1.18,.025,1.18)
	build_safe()
	if not await go(Vector2i(roundi(shore.x/.59),2)):return false
	if not await until_done(func():return ferry.dock_state==(ferry.Dock.CENTER if to_bakehouse else ferry.Dock.BAKEHOUSE),18000):return false
	if not await move_rel(ferry,Vector3(0,.025,0),2100):return false
	if motion.support(room.cooks[actor].position)!=ferry:return false
	var held:int=room.state.held_item(actor)
	if not await until_done(func():return ferry.dock_state==(ferry.Dock.BAKEHOUSE if to_bakehouse else ferry.Dock.CENTER),18000):return false
	if room.state.held_item(actor)!=held or motion.support(room.cooks[actor].position)!=ferry:return false
	return await move_rel(motion,dest,2200) and not room.fallen(actor)

func return_gate()->bool:
	build_safe()
	if not await go(Vector2i(-6,2)):return false
	if not await until_done(func():return motion.portals[0].x>-7,14000):return false
	Input.action_press("move_left")
	var ok:=await until_done(func():return room.cooks[actor].position.x<-7.5,2500)
	stop_input()
	return ok and not room.fallen(actor)

func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(12,35000,true,200.0,"PIZZA LAN watchdog"):return
	ferry=room.get_node("World/Motion/Ferry")
	if not needed(await until_done(func():return game.lan.synced and room.state.phase==State.Phase.RUNNING and room.state.elapsed>=.25 and room.state.clean_plates==3,5000),"actual authority ready"):return
	check(room.networked and room.state.rules.duration==420 and room.stations.size()==37,"actual pizzeria inventory and rules")
	process_frame.connect(sample_phase)
	var raws:=[Item.DOUGH,Item.TOMATO,Item.CHEESE]
	var cuts:=[Item.CUT_DOUGH,Item.CUT_TOMATO,Item.CUT_CHEESE]
	var stocks:=[&"dough",&"tomato",&"cheese"]
	if host:
		for i in 3:
			if not needed(await source_handoff(stocks[i],raws[i],[-1.77,-.59,2.36][i]),"actual high quay Q handoff "+str(stocks[i])):return
			if not needed(await until_done(func():return room.state.slots[&"tray"].item==[Item.TRAY_DOUGH,Item.BASE_3,Item.BASE_7][i],30000),"guest stages real ingredient"):return
		build_safe()
		if not needed(await go(Vector2i(-16,-2)),"host clears return gate"):return
	else:
		for i in 3:
			if not needed(await receive(raws[i]),"actual guest receives "+str(stocks[i])):return
			if not needed(await chop_to_tray(cuts[i]),"actual guest cut and tray"):return
		if not needed(await stable_act(&"plates_2",Item.PLATE),"actual clean plate"):return
		if not needed(await cross_ferry(true),"guest carries clean plate on actual ferry"):return
		if not needed(await stable_act(&"work_b",Item.EMPTY),"guest stages plate in bakehouse"):return
		if not needed(await cross_ferry(false),"guest returns for assembled pizza"):return
		if not needed(await stable_act(&"tray",Item.BASE_7),"guest raw assembled pizza"):return
		if not needed(await cross_ferry(true),"guest carries raw on actual ferry"):return
		if not needed(await stable_act(&"oven",Item.EMPTY),"guest loads real oven"):return
		if not needed(await stable_act(&"work_b",Item.PLATE),"guest picks staged plate"):return
		if not needed(await until_done(func():return room.state.slots[&"oven"].item==Item.HOT_PIZZA,12000),"actual pizza baked"):return
		if not needed(await stable_act(&"oven",Item.PIZZA_DISH),"actual plated pizza"):return
		if not needed(await cross_ferry(false),"guest carries dish on ferry"):return
		if not needed(await return_gate(),"guest carries dish through actual one-way gate"):return
		if not needed(await stable_act(&"hatch",Item.EMPTY),"actual served pizza"):return
		if not needed(await stable_act(&"returns",Item.DIRTY_PLATES),"actual dirty plate"):return
		if not needed(await stable_act(&"sink",Item.EMPTY),"actual sink loaded"):return
		await action(room.state.rules.wash_time+.45)
	if not needed(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0,120000),"actual meal/wash both peers"):return
	process_frame.disconnect(sample_phase)
	check(phases.size()==5 and bad_phases==0,"actual five docking phase positions, shader and local HUD")
	print("PIZZA LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," score=",room.state.score," elapsed=",room.state.elapsed," phases=",phases," bad=",bad_phases)
	if failures>0:quit(1);return
	var barrier:=args[2]
	if not needed(storm_score_marker(barrier.path_join("pizza-"+args[0])),"actual score marker"):return
	if host:
		if not needed(await until_done(func():return FileAccess.file_exists(barrier.path_join("pizza-guest")),10000),"guest strict marker"):return
		var f:=FileAccess.open(barrier.path_join("pizza-guest"),FileAccess.READ)
		if not needed(f!=null and f.get_length()==4 and f.get_32()==room.state.score,"both real scores before clock"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not needed(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result"):return
	await return_lan_map(12,.9)
	print("PIZZA LAN ",args[0]," returned flag failures=",failures)
	await close_lan_game(.9)
