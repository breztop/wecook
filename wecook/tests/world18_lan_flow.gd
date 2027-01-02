extends "res://tests/world01_actual_lan.gd"
var phases:Dictionary={}
var bad:=0
func needed(ok:bool,label:String)->bool:
	check(ok,label)
	print("CANYON STEP ",actor," ",label," ",ok," t=",room.state.elapsed)
	if not ok:quit(1)
	return ok
func quadrant(p:Vector3)->Vector2i:
	return Vector2i(-1 if p.x<0 else 1,-1 if p.z<0 else 1)
func build_safe()->void:
	super.build_safe()
	var zone:=quadrant(room.cooks[actor].position)
	for c in safe.keys():
		if absi(c.x)<4 or quadrant(at(c))!=zone or motion.support(at(c))==null:safe.erase(c)
func cross(side:int)->bool:
	var here:=quadrant(room.cooks[actor].position)
	if here.x==side:return true
	var z:=here.y*2.95
	build_safe()
	if not await go(Vector2i(here.x*4,here.y*5)):return false
	if not await until_done(func():
		var p:Dictionary=motion.shuttle.timeline(motion.clock)
		return p.stopped and int(p.dock)==(0 if here.y<0 else 1) and p.remaining>2.5,38000):return false
	var held:=room.state.held_item(actor)
	return await move_rel(motion,Vector3(side*2.36,.025,z),3500) and not room.fallen(actor) and room.state.held_item(actor)==held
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
func sample_phase()->void:
	if not is_instance_valid(room) or not game.lan._round_live:return
	var shuttle=motion.shuttle
	var p:Dictionary=shuttle.timeline(motion.clock)
	var key:=str(p.dock)+"/"+str(p.leg)+"/"+str(shuttle.warning_active(p))
	if phases.has(key):return
	var ok:bool=shuttle.position.distance_to(shuttle.home+shuttle.offset(motion.clock))<.002 and shuttle.get_node("Floor").collision_layer==int(p.stopped)
	for entry in motion.dock_arrows:
		var open:bool=p.stopped and p.dock==entry.dock
		var color:Color=shuttle.SIGNAL_READY if open else shuttle.SIGNAL_CLOSED
		if open and shuttle.warning_active(p):color=shuttle.SIGNAL_RED if shuttle.warning_lit(p) else shuttle.SIGNAL_DARK
		ok=ok and entry.arrows[0].material_override.albedo_color==color
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	var hint:String=room.phase_tip()
	ok=ok and (hint.is_empty() or panel.visible and panel.get_node("Text").text==hint)
	phases[key]=room.state.elapsed
	if not ok:bad+=1
func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(14,35000,true,240.0,"CANYON LAN watchdog"):return
	if not needed(await until_done(func():return game.lan.synced and room.state.phase==State.Phase.RUNNING and room.state.elapsed>=.25 and room.state.clean_plates==2,5000),"actual authority ready"):return
	check(room.state.rules.duration==487 and room.stations.size()==26,"actual original canyon and 26 stations")
	process_frame.connect(sample_phase)
	var north:=room.cooks[actor].position.z<0
	if north:
		if not needed(await cross(-1),"north reaches stock bank"):return
		for i in 3:
			var stock:StringName=[&"dough",&"tomato",&"cheese"][i]
			var raw:int=[Item.DOUGH,Item.TOMATO,Item.CHEESE][i]
			if not needed(await until_done(func():return room.state.slots[&"work_9"].item==Item.EMPTY,35000),"handoff free"):return
			if not needed(await stable_act(stock,raw),"actual stock "+str(stock)):return
			if not needed(await stable_act(&"work_9",Item.EMPTY),"actual handoff "+str(stock)):return
		if not needed(await cross(1),"north crosses actual cart to oven"):return
		if not needed(await until_done(func():return room.state.slots[&"work_16"].item==Item.BASE_7,90000),"assembled tray arrived east divider"):return
		if not needed(await stable_act(&"work_16",Item.BASE_7),"north receives actual tray"):return
		if not needed(await stable_act(&"oven",Item.EMPTY),"north loads oven"):return
		if not needed(await until_done(func():return room.state.slots[&"work_17"].item==Item.PLATE,20000),"finite plate handed over"):return
		if not needed(await stable_act(&"work_17",Item.PLATE),"north receives finite plate"):return
		if not needed(await until_done(func():return room.state.slots[&"oven"].item==Item.HOT_PIZZA,18000),"actual baked pizza"):return
		if not needed(await stable_act(&"oven",Item.PIZZA_DISH),"pizza plated"):return
		if not needed(await stable_act(&"work_16",Item.EMPTY),"pizza passed across divider"):return
		if not needed(await stable_act(&"oven",Item.TRAY_0),"empty tray recovered"):return
		if not needed(await stable_act(&"work_17",Item.EMPTY),"empty tray staged"):return
	else:
		if not needed(await cross(-1),"south crosses cart to prep"):return
		for raw in [Item.DOUGH,Item.TOMATO,Item.CHEESE]:
			if not needed(await until_done(func():return room.state.slots[&"work_9"].item==raw,45000),"raw handoff visible"):return
			if not needed(await stable_act(&"work_9",raw),"south takes actual raw"):return
			if not needed(await auto_target(&"prep"),"south targets real board"):return
			await action(room.state.rules.chop_time+.45)
			var cut:int={Item.DOUGH:Item.CUT_DOUGH,Item.TOMATO:Item.CUT_TOMATO,Item.CHEESE:Item.CUT_CHEESE}[raw]
			if not needed(await until_done(func():return room.state.slots[&"prep"].item==cut,3500),"actual ingredient chopped"):return
			if not needed(await stable_act(&"prep",cut),"take chopped item"):return
			if not needed(await stable_act(&"work_14",Item.EMPTY),"assemble pizza on finite tray"):return
		if not needed(await stable_act(&"work_14",Item.BASE_7),"assembled tray taken"):return
		if not needed(await cross(1),"south carries actual tray over cart"):return
		if not needed(await stable_act(&"work_16",Item.EMPTY),"east divider tray handoff"):return
		if not needed(await stable_act(&"plates",Item.PLATE),"finite plate taken"):return
		if not needed(await stable_act(&"work_17",Item.EMPTY),"clean plate staged"):return
		if not needed(await until_done(func():return room.state.slots[&"work_16"].item==Item.PIZZA_DISH,45000),"actual plated pizza visible"):return
		if not needed(await stable_act(&"work_16",Item.PIZZA_DISH),"south takes hot pizza"):return
		if not needed(await stable_act(&"hatch",Item.EMPTY),"south serves pizza"):return
		if not needed(await stable_act(&"returns",Item.DIRTY_PLATES),"take dirty return"):return
		if not needed(await stable_act(&"sink",Item.EMPTY),"load sink"):return
		await action(room.state.rules.wash_time+.45)
		if not needed(await until_done(func():return room.state.slots[&"work_17"].item==Item.TRAY_0,10000),"tray returned to handoff"):return
		if not needed(await stable_act(&"work_17",Item.TRAY_0),"south recovers same tray"):return
		if not needed(await cross(-1),"return tray over cart"):return
		if not needed(await stable_act(&"work_14",Item.EMPTY),"empty tray returned"):return
	if not needed(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0 and room.state.slots[&"work_14"].item==Item.TRAY_0,150000),"both real meal wash tray restored"):return
	process_frame.disconnect(sample_phase)
	check(phases.size()>=4 and bad==0,"real independent synchronized cart phases and HUD")
	print("CANYON LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," score=",room.state.score," elapsed=",room.state.elapsed," phases=",phases," bad=",bad)
	if failures>0:quit(1);return
	var barrier:=args[2]
	if not needed(storm_score_marker(barrier.path_join("canyon-"+args[0])),"actual score marker"):return
	if host:
		if not needed(await until_done(func():return FileAccess.file_exists(barrier.path_join("canyon-guest")),10000),"guest strict marker"):return
		var f:=FileAccess.open(barrier.path_join("canyon-guest"),FileAccess.READ)
		if not needed(f!=null and f.get_length()==4 and f.get_32()==room.state.score,"both real scores before clock"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not needed(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result"):return
	await return_lan_map(14,.9)
	print("CANYON LAN ",args[0]," returned flag failures=",failures)
	await close_lan_game(.9)
