extends "res://tests/world01_actual_lan.gd"
var phases:Dictionary={}
var bad_phases:=0
func needed(ok:bool,label:String)->bool:
	check(ok,label)
	if ok:print("BRIDGE STEP ",actor," ",label," t=",room.state.elapsed)
	else:quit(1)
	return ok
func zone(x:float)->int:
	if x<-8.023:return 0
	if x>-4.721 and x<.001:return 1
	if x>3.539:return 2
	return -1
func build_safe()->void:
	super.build_safe()
	var here:=zone(room.cooks[actor].position.x)
	for c in safe.keys():
		if motion.support(at(c))==null or zone(at(c).x)!=here:safe.erase(c)
func bridge_cross(index:int,right:bool)->bool:
	var deck=motion.bridges[index]
	var sign_dir:=1.0 if right else -1.0
	var start:=Vector3(roundf((deck.position.x-sign_dir*(deck.extent.x+.62))/.59)*.59,.025,0)
	var end:=Vector3(roundf((deck.position.x+sign_dir*(deck.extent.x+.62))/.59)*.59,.025,0)
	build_safe()
	if not await go(Vector2i(roundi(start.x/.59),0)):return false
	if not await until_done(func():return deck.visible and motion.bridge_remaining(deck,motion.clock)>2.4,15000):return false
	var held:=room.state.held_item(actor)
	var ok:=await move_rel(motion,end,3000)
	return ok and not room.fallen(actor) and room.state.held_item(actor)==held and zone(room.cooks[actor].position.x)==(index+1 if right else index)
func sample_phase()->void:
	if not is_instance_valid(room) or not game.lan._round_live:return
	var p:=int(motion.bridges[0].visible)+2*int(motion.bridges[1].visible)
	var warning:=false
	var ok:=true
	for beacon in motion.bridge_signals:
		var deck=beacon.deck
		var remaining:float=motion.bridge_remaining(deck,motion.clock)
		var warn:bool=deck.visible and remaining<=3.0
		warning=warning or warn
		var flash:bool=fposmod(remaining,.5)>=.25
		var expected:=Color("ff1824") if warn and flash else Color("521218") if warn else Color("65e6a9") if deck.visible else Color("c41e2b")
		ok=ok and beacon.lamp.material_override.albedo_color==expected
		ok=ok and (motion.support(deck.position)==deck)==deck.visible and deck.get_node("Floor").collision_layer==int(deck.visible)
	p+=4*int(warning)
	if phases.has(p):return
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	var hint:String=room.phase_tip()
	ok=ok and (hint.is_empty() or panel.visible and panel.get_node("Text").text==hint)
	if not ok:bad_phases+=1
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


func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(13,35000,true,220.0,"BRIDGE LAN watchdog"):return
	if not needed(await until_done(func():return game.lan.synced and room.state.phase==State.Phase.RUNNING and room.state.elapsed>=.25 and room.state.clean_plates==3,5000),"actual authority ready"):return
	check(room.networked and room.state.rules.duration==429 and room.stations.size()==21,"real theatre and original rules")
	process_frame.connect(sample_phase)
	if host:
		for i in 2:
			var raw:int=[Item.BUN,Item.BEEF][i]
			var stock:StringName=[&"bun",&"beef"][i]
			var table:StringName=[&"work_8",&"work_11"][i]
			if not needed(await stable_act(stock,raw),"actual stock "+str(stock)):return
			if not needed(await bridge_cross(0,true),"carry ingredient over left bridge"):return
			if not needed(await stable_act(table,Item.EMPTY),"stage ingredient "+str(table)):return
			if not needed(await bridge_cross(0,false),"return across left bridge"):return
		build_safe()
		if not needed(await go(Vector2i(-18,2)),"host park away from approach"):return
	else:
		if not needed(await until_done(func():return room.state.slots[&"work_11"].item==Item.BEEF and room.state.slots[&"work_8"].item==Item.BUN,75000),"actual two stocked tables"):return
		if not needed(await bridge_cross(1,false),"guest crosses right bridge for beef"):return
		if not needed(await stable_act(&"work_11",Item.BEEF),"guest takes staged beef"):return
		if not needed(await bridge_cross(1,true),"guest carries beef to prep"):return
		if not needed(await auto_target(&"prep_2"),"guest targets prep"):return
		await action(room.state.rules.chop_time+.45)
		if not needed(await until_done(func():return room.state.slots[&"prep_2"].item==Item.CUT_BEEF,3500),"actual beef cut"):return
		await action()
		if not needed(await until_done(func():return room.state.held_item(actor)==Item.CUT_BEEF,3500),"guest takes cut meat"):return
		if not needed(await bridge_cross(1,false),"guest carries cut beef to pan"):return
		if not needed(await stable_act(&"pan_2",Item.EMPTY),"real cook patty"):return
		if not needed(await bridge_cross(1,true),"guest returns for finite plate"):return
		if not needed(await stable_act(&"plates_2",Item.PLATE),"actual clean plate"):return
		if not needed(await bridge_cross(1,false),"guest brings clean plate back"):return
		if not needed(await until_done(func():return room.state.slots[&"pan_2"].item==Item.HOT_BEEF,12000),"actual patty cooked"):return
		if not needed(await stable_act(&"pan_2",Item.BEEF_DISH),"patty plated"):return
		if not needed(await stable_act(&"work_8",Item.BURGER_DISH),"actual burger assembled"):return
		if not needed(await bridge_cross(1,true),"burger delivered over real bridge"):return
		if not needed(await stable_act(&"hatch",Item.EMPTY),"guest serves actual burger"):return
		if not needed(await stable_act(&"returns",Item.DIRTY_PLATES),"actual dirty plate"):return
		if not needed(await stable_act(&"sink",Item.EMPTY),"actual sink loaded"):return
		await action(room.state.rules.wash_time+.45)
	if not needed(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0,150000),"actual meal/wash both peers"):return
	process_frame.disconnect(sample_phase)
	check(phases.size()>=4 and bad_phases==0,"actual independent phases and lamps/HUD")
	print("BRIDGE LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," score=",room.state.score," elapsed=",room.state.elapsed," phases=",phases," bad=",bad_phases)
	if failures>0:quit(1);return
	var barrier:=args[2]
	if not needed(storm_score_marker(barrier.path_join("bridge-"+args[0])),"actual score marker"):return
	if host:
		if not needed(await until_done(func():return FileAccess.file_exists(barrier.path_join("bridge-guest")),10000),"guest strict marker"):return
		var f:=FileAccess.open(barrier.path_join("bridge-guest"),FileAccess.READ)
		if not needed(f!=null and f.get_length()==4 and f.get_32()==room.state.score,"both real scores before clock"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not needed(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result"):return
	await return_lan_map(13,.9)
	print("BRIDGE LAN ",args[0]," returned flag failures=",failures)
	await close_lan_game(.9)
