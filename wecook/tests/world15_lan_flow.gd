extends "res://tests/world01_actual_lan.gd"
## Use the actual north prep and southern delivery/wash. The original pan
## arm rotates normally; real food and the counter's cargo cross its phases.
var wheel:Node3D
var samples:Dictionary={}
var bad_samples:=0

func sample_wheel()->void:
	if not is_instance_valid(room) or not game.lan._round_live or not is_instance_valid(wheel):return
	var phase:int=wheel.phase_state
	if phase<0 or phase>3 or samples.has(phase):return
	var angle:float=wheel.turntable_angle(motion.clock)
	for id in [&"pan",&"west_pan_rest"]:
		var home:Vector3=Vector3(-3.54,0,-.59) if id==&"pan" else Vector3(-2.36,0,-.59)
		var expected:Vector3=wheel.home+(home-wheel.home).rotated(Vector3.UP,angle)
		if room.stations[id].position.distance_to(expected)>.002:bad_samples+=1
	if phase!=wheel.phase_at(motion.clock) or wheel.phase_material.albedo_color!=wheel.PHASE_COLORS[phase]:bad_samples+=1
	game._refresh_hud()
	var panel:=game.hud.get_node("Layout/LessonCoach")
	if room.state.elapsed<=28.0 and (not panel.visible or panel.get_node("Text").text!=room.phase_tip()):bad_samples+=1
	samples[phase]=room.state.elapsed

func needed(ok:bool,label:String)->bool:
	check(ok,label)
	if ok:print("WHEEL STEP ",actor," ",label," t=",room.state.elapsed)
	else:quit(1)
	return ok

func until_done(done:Callable,limit:=5000)->bool:
	var deadline:=Time.get_ticks_msec()+limit
	while is_instance_valid(room) and not done.call() and Time.get_ticks_msec()<deadline:await process_frame
	return is_instance_valid(room) and done.call()

# A remote focus prediction is not authority acknowledgement. Wait for
# actual legal settled target, then retry only if the held item did not
# change and the original interaction remains legal.
func act_take(id:StringName,item:int)->bool:
	var before:int=room.state.held_item(actor)
	for attempt in 3:
		if not await auto_target(id):continue
		var stable:=0
		var deadline:=Time.get_ticks_msec()+1500
		while stable<4 and Time.get_ticks_msec()<deadline:
			await physics_frame
			if room.focused.get(actor,&"")==id and room.state.can_use(actor,id):stable+=1
			else:stable=0
		if stable<4:continue
		await action(.18)
		if await until_done(func():return room.state.held_item(actor)==item,1600):return true
		print("WHEEL actual input retry ",actor," ",id," held=",room.state.held_item(actor)," focus=",room.focused.get(actor,&"")," pos=",room.cooks[actor].position," plan=",room.state.resolve_hand(actor,id)," network=",game.lan.action_error())
		if room.state.held_item(actor)!=before or not room.state.can_use(actor,id):return false
	return false

func stationary_take(id:StringName,held:int,expected:int,north:bool)->bool:
	var start:=Time.get_ticks_msec()
	var last_cycle:=-1
	# Parked horizontal arm: both north and south can access the same
	# normal pan/counter from their own side. Wait for the real rotation.
	while Time.get_ticks_msec()-start<42000:
		if room.state.held_item(actor)!=held:
			print("WHEEL held transition ",actor," ",id," held=",room.state.held_item(actor)," expected=",expected," slot=",room.state.slots[id].item)
			return room.state.held_item(actor)==expected
		var t:=fposmod(motion.clock,28.0)
		if t<10.6 and wheel.phase_state==0:
			var p:Vector3=room.stations[id].position
			var cell:=Vector2i(roundi(p.x/.59),roundi(p.z/.59)+( -2 if north else 2))
			build_safe()
			var cycle:=floori(motion.clock/28.0)
			if cycle!=last_cycle:
				last_cycle=cycle
				print("WHEEL target ",actor," ",id," t=",room.state.elapsed," from=",room.cooks[actor].position," to=",at(cell)," safe=",safe.has(cell)," plan=",room.state.resolve_hand(actor,id))
			if await target(id,cell):
				if fposmod(motion.clock,28.0)>=11.6:continue
				await action()
				if await until_done(func():return room.state.held_item(actor)==expected,1200):return true
		await process_frame
	print("WHEEL stationary timed out ",actor," ",id," t=",room.state.elapsed," held=",room.state.held_item(actor)," slot=",room.state.slots[id].item," pos=",room.cooks[actor].position)
	return false

func crossing_south()->bool:
	build_safe()
	if not await go(Vector2i(-6,-5)):return false
	if not await until_done(func():var t:=fposmod(motion.clock,28.0);return t>=17.2 and t<20.0,32000):return false
	return await move_rel(motion,Vector3(-3.54,.025,1.77),2500) and not room.fallen(actor)

func run():
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="host"
	if not await start_lan_level(11,35000,true,160.0,"WHEEL LAN watchdog"):return
	wheel=room.get_node("World/Motion/Turntable")
	if not needed(await until_done(func():return game.lan.synced and room.state.phase==State.Phase.RUNNING and room.state.elapsed>=.25 and room.state.clean_plates==3,5000),"actual authority clock and initial plate stock ready"):return
	check(room.networked and room.state.rules.duration==385 and room.state.rules.plate_stock==3 and room.stations.size()==32,"canonical actual wheelhouse rules")
	check(room.cooks[2].visible and room.follow_actor==actor,"independent local cameras")
	process_frame.connect(sample_wheel)
	var north:=room.spawns[actor].position.z<0
	var panel:=game.hud.get_node("Layout/LessonCoach")
	game._refresh_hud()
	check(panel.visible and panel.get_node("Text").text==room.phase_tip(),"local actual wheel phase HUD")
	if north:
		# Stage bun while the first arm is parked, before slow chopping.
		# This is a real alternative strategy which avoids idle dwelling
		# beside rotating collision while holding the cooked patty.
		if not needed(await act_take(&"bun",Item.BUN),"actual bun"):return
		if not needed(await stationary_take(&"west_pan_rest",Item.BUN,Item.EMPTY,true),"real bun staged on moving rest"):return
		var before:Vector3=room.stations[&"west_pan_rest"].position
		if not needed(await act_take(&"beef",Item.BEEF),"actual north beef"):return
		if not needed(await auto_target(&"prep"),"actual north chopping board"):return
		await action(room.state.rules.chop_time+.35);await action()
		if not needed(await until_done(func():return room.state.held_item(actor)==Item.CUT_BEEF),"real chopped patty"):return
		if not needed(await stationary_take(&"pan",Item.CUT_BEEF,Item.EMPTY,true),"real load moving end pan"):return
		if not needed(await until_done(func():return room.stations[&"west_pan_rest"].position.distance_to(before)>.5,25000),"real counter rotates carrying bun"):return
		if not needed(room.state.slots[&"west_pan_rest"].item==Item.BUN,"unique actual bun preserved during arm rotation"):return
		if not needed(await crossing_south(),"actual opening used to cross north to south"):return
		build_safe()
		if not needed(await go(Vector2i(-10,3)),"host clears south lane"):return
	else:
		if not needed(await act_take(&"plates",Item.PLATE),"actual south plate"):return
		if not needed(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_BEEF,50000),"real cooked rotating end pan"):return
		if not needed(await until_done(func():return room.state.slots[&"west_pan_rest"].item==Item.BUN and room.state.elapsed>17.0,45000),"actual carried bun while rotating"):return
		if not needed(await stationary_take(&"pan",Item.PLATE,Item.BEEF_DISH,false),"real plated beef from rotating pan"):return
		# The earlier diagnostic proved an idle cook near the moving arm
		# is physically pushed to the north, leaving the south target
		# disconnected. Walk out of the authored sweep before waiting.
		if not needed(await move_rel(motion,Vector3(room.cooks[actor].position.x,.025,2.95),2200),"guest carries real patty clear of rotating sweep"):return
		if not needed(await stationary_take(&"west_pan_rest",Item.BEEF_DISH,Item.BURGER_DISH,false),"real bun combines from moving rest"):return
		if not needed(await move_rel(motion,Vector3(room.cooks[actor].position.x,.025,2.95),2200),"guest carries actual burger clear of sweep"):return
		if not needed(await act_take(&"hatch",Item.EMPTY),"real served burger"):return
		if not needed(await act_take(&"returns",Item.DIRTY_PLATES),"real dirty plate"):return
		if not needed(await act_take(&"sink",Item.EMPTY),"real sink loading"):return
		await action(room.state.rules.wash_time+.4)
	if not needed(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0,70000),"actual meal and wash on both peers"):return
	# At this score check, the clock has never been accelerated.
	if not needed(samples.size()==4 and bad_samples==0,"all four actual replicated angles, color and local HUD"):return
	process_frame.disconnect(sample_wheel)
	print("WHEEL signal samples ",samples," invariant failures=",bad_samples)
	print("WHEEL LAN ",args[0]," served=",room.state.served," score=",room.state.score," washed=",room.state.plates_washed," elapsed=",room.state.elapsed)
	var barrier:=args[2]
	if not needed(storm_score_marker(barrier.path_join("wheel-"+args[0])),"actual score marker"):return
	if host:
		if not needed(await until_done(func():return FileAccess.file_exists(barrier.path_join("wheel-guest")),10000),"guest strict marker"):return
		var f:=FileAccess.open(barrier.path_join("wheel-guest"),FileAccess.READ)
		if not needed(f!=null and f.get_length()==4 and f.get_32()==room.state.score,"both actual scores verified before clock"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not needed(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result"):return
	await return_lan_map(11,.9)
	print("WHEEL LAN ",args[0]," returned flag failures=",failures)
	await close_lan_game(.9)
