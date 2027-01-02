extends "res://tests/world01_actual_lan.gd"
## Real two-player cooking and the moving freight shared across the gorge.
func build_safe()->void:
	super.build_safe()
	var side:=signf(room.spawns[actor].position.x)
	for cell in safe.keys():
		if cell.x*side<3 or motion.support(at(cell))==null or absf(at(cell).z-.59)<.87:safe.erase(cell)

func required(ok:bool,label:String)->bool:
	check(ok,label)
	if ok:print("ORE STEP ",actor," ",label," t=",room.state.elapsed)
	else:quit(1)
	return ok

func until_done(done:Callable,limit:=5000)->bool:
	var deadline:=Time.get_ticks_msec()+limit
	while is_instance_valid(room) and not done.call() and Time.get_ticks_msec()<deadline:await process_frame
	return is_instance_valid(room) and done.call()

func cross_rail(south:bool,side:int)->bool:
	build_safe()
	if not await go(Vector2i(side*3,-1 if south else 5)):return false
	# The authored rail is dangerous. Cross at the inner bank when both
	# carts are physically clear, before the approaching cart reaches us.
	if not await until_done(func():
		for cart in motion.carts:
			if absf(cart.position.x-side*1.77)<cart.length*.59+1.45:return false
		return true,30000):return false
	return await move_rel(motion,Vector3(side*1.77,.025,2.95 if south else -.59),2500) and not room.fallen(actor)

func cart_action(id:StringName,held:int,expected:int,west:bool)->bool:
	# West accesses the home dock from the north; east receives from south.
	var x:float={"rice":-4.13,"beef":-7.67,"shuttle": -5.31 if west else 1.77}.get(id,0.0)
	var spot:=Vector2i(roundi(x/.59),-1 if west else 3)
	build_safe()
	if not await go(spot):return false
	var since:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-since<25000:
		if absf(room.stations[id].position.x-x)<.06 and room.state.held_item(actor)==held:
			if await focus(motion,id,at(spot)):
				await action()
				if await until_done(func():return room.state.held_item(actor)==expected,1800):return true
		await process_frame
	return false

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="host"
	if not await start_lan_level(10,35000,true,180.0,"ORE LAN watchdog"):return
	check(room.networked and room.state.rules.duration==451 and room.state.rules.plate_stock==3,"actual world14 rules")
	var west:=room.spawns[actor].position.x<0
	check(room.motion.carts.size()==2 and room.motion.carts[0].get("signal_state")!=null,"actual cart warning replica")
	check(room.stations.size()==54 and room.cooks[2].visible and room.follow_actor==actor,"canonical stations and separate cameras")
	for phase in [1.0,3.0,9.0]:
		if not required(await until_done(func():return room.state.elapsed>=phase,15000),"actual natural cart phase"):return
		var a=motion.carts[0];var b=motion.carts[1]
		check(absf(a.position.x-(a.home.x+a.offset(motion.clock).x))<.001 and absf(b.position.x-(b.home.x+b.offset(motion.clock).x))<.001,"actual cart clocks")
		check(absf(room.stations[&"shuttle"].position.x-a.position.x-.59)<.001 and absf(room.stations[&"shuttle_2"].position.x-b.position.x+1.77)<.001,"actual attached cargo")
		check(a.signal_state==a.departure_phase(motion.clock) and b.signal_state==b.departure_phase(motion.clock),"actual warning synchronized")
		game._refresh_hud()
		check(game.hud.get_node("Layout/LessonCoach").visible and game.hud.get_node("Layout/LessonCoach/Text").text==room.phase_tip(),"actual phase HUD")
	if failures>0:quit(1);return
	if west:
		if not required(await cart_action(&"rice",Item.EMPTY,Item.RICE,true),"west collects actual moving rice"):return
		if not required(await act_take(&"stove",Item.EMPTY),"west loads rice"):return
		if not required(await act_take(&"plates",Item.PLATE),"west collects plate"):return
		if not required(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_READY,20000),"actual rice cooked"):return
		if not required(await act_take(&"stove",Item.RICE_PLATE),"west plates rice"):return
		if not required(await act_take(&"wrap",Item.RICE_WRAP_DISH),"west combines wrap"):return
		if not required(await cart_action(&"shuttle",Item.RICE_WRAP_DISH,Item.EMPTY,true),"west sends rice wrap"):return
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.EMPTY,25000),"east receives wrap"):return
		if not required(await cart_action(&"beef",Item.EMPTY,Item.BEEF,true),"west takes actual moving beef"):return
		if not required(await cross_rail(true,-1),"west crosses actual rail safely"):return
		if not required(await auto_target(&"prep"),"west actual chopping board"):return
		await action(room.state.rules.chop_time+.4);await action()
		if not required(await until_done(func():return room.state.held_item(actor)==Item.CUT_BEEF),"actual beef cut"):return
		if not required(await cross_rail(false,-1),"west returns over actual rail"):return
		if not required(await cart_action(&"shuttle",Item.CUT_BEEF,Item.EMPTY,true),"west sends cut beef"):return
	else:
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.RICE_WRAP_DISH,60000),"east sees freight rice"):return
		if not required(await cart_action(&"shuttle",Item.EMPTY,Item.RICE_WRAP_DISH,false),"east receives real rice wrap"):return
		if not required(await act_take(&"work_12",Item.EMPTY),"east stages wrap"):return
		if not required(await until_done(func():return room.state.slots[&"shuttle"].item==Item.CUT_BEEF,60000),"east sees freight beef"):return
		if not required(await cart_action(&"shuttle",Item.EMPTY,Item.CUT_BEEF,false),"east collects beef"):return
		if not required(await act_take(&"pan",Item.EMPTY),"east loads pan"):return
		if not required(await act_take(&"work_12",Item.RICE_WRAP_DISH),"east recovers wrap"):return
		if not required(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_BEEF,20000),"actual hot beef"):return
		if not required(await act_take(&"pan",Item.BEEF_WRAP_DISH),"east combines cooked burrito"):return
		if not required(await cross_rail(false,1),"east crosses rail with actual meal"):return
		if not required(await act_take(&"hatch",Item.EMPTY),"east serves real order"):return
		if not required(await act_take(&"returns",Item.DIRTY_PLATES),"east takes dirty plate"):return
		if not required(await act_take(&"sink",Item.EMPTY),"east drops dirty plate"):return
		await action(room.state.rules.wash_time+.4)
	if not required(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.score>0,70000),"actual dish, score and wash both peers"):return
	print("ORE LAN ",args[0]," served=",room.state.served," score=",room.state.score," washed=",room.state.plates_washed," elapsed=",room.state.elapsed)
	var barrier:=args[2]
	if not required(storm_score_marker(barrier.path_join("ore-"+args[0])),"actual score marker"):return
	if host:
		if not required(await until_done(func():return FileAccess.file_exists(barrier.path_join("ore-guest")),10000),"guest marker"):return
		var f:=FileAccess.open(barrier.path_join("ore-guest"),FileAccess.READ)
		if not required(f!=null and f.get_length()==4 and f.get_32()==room.state.score,"strict peer score"):return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	if not required(await until_done(func():return game.page is Game.ShiftResult,10000),"settled result"):return
	await return_lan_map(10,.9)
	await close_lan_game(.9)
