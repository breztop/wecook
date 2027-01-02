extends "res://tests/world12_storm_flow.gd"
const FoodPass := preload("res://kitchen/rules/food_pass.gd")
var ferry:Node3D
var trips:=0
var gates:=0
var throws:=0
var deliveries:=0
func route(source:StringName,goal:StringName,actor:int)->int:
	var from:Dictionary={}
	for cell in approaches[source]:from[cell]=0
	var steps:=distances(from,regions[actor]);var best:=9999
	for cell in approaches[goal]:best=mini(best,steps.get(cell,9999))
	return best
func from_position(actor:int)->Dictionary:
	return grid_region(kitchen.cooks[actor].position)
func position_in_region(actor:int,at:Vector3)->bool:
	var reg:=from_position(actor)
	var cell:=Vector2i(roundi(at.x/.59),roundi(at.z/.59))
	if not reg.has(cell):return false
	kitchen.cooks[actor].position=Vector3(cell.x*.59,.025,cell.y*.59)
	return true
func wait_for(t:float)->void:
	kitchen.advance_work(maxf(0,t-kitchen.state.elapsed),{})
	kitchen.refresh_world();await physics_frame
func use_now(id:StringName,actor:int,work:=0.0)->void:
	await physics_frame
	regions[actor]=from_position(actor);collect_approaches(actor)
	check(not approaches[id].is_empty(),"actual reachable target "+str(id))
	if approaches[id].is_empty():return
	use_connected(id,actor,work)
func go_gate(actor:int,service:bool)->void:
	var at:=Vector3(-9.44 if service else -3.54,.025,1.18)
	check(position_in_region(actor,at),"gate approach in actual connected island")
	var tries:=0
	while (kitchen.motion.portals[0].x<-7)!=service and tries<50:
		await wait_for(kitchen.state.elapsed+.2);tries+=1
	check((kitchen.motion.portals[0].x<-7)==service,"wait actual directed gate")
	var from:float=kitchen.cooks[actor].position.x
	for i in 70:
		tick(actor,Vector2.RIGHT if service else Vector2.LEFT)
		if absf(kitchen.cooks[actor].position.x-from)>2.7:break
	await physics_frame
	print("GATE ",actor," ",service," t ",kitchen.state.elapsed," pos ",kitchen.cooks[actor].position," active ",kitchen.motion.portals[0]," held ",kitchen.state.held_item(actor))
	check(kitchen.cooks[actor].position.x>-6 if service else kitchen.cooks[actor].position.x<-7.5,"physical one-way portal crossing")
	check(not kitchen.fallen(actor),"portal arrival supported")
	gates+=1
func wait_dock(center:bool)->void:
	for i in 60:
		var yes:=absf(ferry.offset(kitchen.state.elapsed).x-(0.0 if center else ferry.travel.x))<.0001
		var safe:bool=ferry.dock_phase(kitchen.state.elapsed)==(ferry.Dock.CENTER if center else ferry.Dock.BAKEHOUSE)
		if yes and safe:return
		await wait_for(kitchen.state.elapsed+.2)
	check(false,"never found actual sustained docking")
func go_ferry(actor:int,to_bakehouse:bool)->void:
	var source:=Vector3(1.18 if to_bakehouse else 8.26,.025,1.18)
	var dest:=Vector3(8.26 if to_bakehouse else 1.18,.025,1.18)
	var source_center:=to_bakehouse
	# While docked, the connected approaches may have placed the replay
	# cook on the ferry; otherwise board from the real stationary island.
	if kitchen.motion.support(kitchen.cooks[actor].position)!=ferry:
		check(position_in_region(actor,source),"actual island boarding approach")
		await wait_dock(source_center)
		await physics_frame
		check(await walk_to(actor,func():return Vector3(ferry.position.x,.025,1.18),1.9),"real continuous boarding")
	else:
		# Already on the ferry at a real counter approach. Reach its middle.
		check(await walk_to(actor,func():return Vector3(ferry.position.x,.025,1.18),1.5),"move to real ferry center")
	check(kitchen.motion.support(kitchen.cooks[actor].position)==ferry,"cook on real ferry deck")
	var held:int=kitchen.state.held_item(actor)
	var start:float=ferry.position.x
	var boarded:bool=false
	for i in 720:
		tick(actor,Vector2.ZERO)
		if absf(ferry.position.x-start)>1.0:boarded=true
		var expected:int=ferry.Dock.BAKEHOUSE if to_bakehouse else ferry.Dock.CENTER
		if ferry.dock_state==expected and boarded:break
	check(boarded and kitchen.motion.support(kitchen.cooks[actor].position)==ferry,"real player carried across water")
	check(kitchen.state.held_item(actor)==held and not kitchen.fallen(actor),"held item stays with rider")
	await physics_frame
	check(await walk_to(actor,func():return dest,1.9),"real continuous disembark")
	check(not kitchen.fallen(actor),"no falling at actual dock")
	trips+=1
func stage_on_dock(id:StringName,actor:int,center:bool)->void:
	var at:=Vector3(1.18 if center else 8.26,.025,1.18)
	if kitchen.motion.support(kitchen.cooks[actor].position)!=ferry:
		check(position_in_region(actor,at),"actual dock staging approach")
	await wait_dock(center)
	await use_now(id,actor)
func ground_throw(actor:int,stock:StringName,z:float,game:Game,dir:String)->Dictionary:
	await use_now(stock,actor)
	var item:int=kitchen.state.held_item(actor)
	check(item!=Item.EMPTY,"actual raw stock for throw")
	check(position_in_region(actor,Vector3(-8.26,.025,z)),"real high quay release")
	var aim=kitchen.flight.aim_path(actor,Vector2.RIGHT)
	check(aim.target.x>=-5.31 and aim.target.x<=1.77,"actual downward target on center island")
	if throws in [0,6]:
		report_tip(game,"向中岛投食材")
		if throws==0:await snap(dir,"throw")
	check(kitchen.flight.launch(actor,Vector2.RIGHT),"real launch")
	var parcel_id:int=kitchen.flight.food.parcels.keys().back()
	await wait_for(kitchen.state.elapsed+FoodPass.TIME+.025)
	check(kitchen.state.held_item(actor)==Item.EMPTY,"throw clears hand once")
	throws+=1
	if kitchen.co_op:check(position_in_region(actor,Vector3(-10.62,.025,.59)),"leave the real portal clear for the other cook")
	return {"id":parcel_id,"item":item,"station":aim.station}
func receive_raw(actor:int,info:Dictionary)->void:
	if kitchen.state.held_item(actor)==info.item:return
	if kitchen.flight.food.parcels.has(info.id):
		var parcel=kitchen.flight.food.parcels[info.id]
		var best:=1.0
		var position:=Vector3.INF
		for cell in from_position(actor):
			var p:=Vector3(cell.x*.59,.025,cell.y*.59)
			var dist:float=p.distance_to(parcel.target.slide(Vector3.UP))
			if dist<best:best=dist;position=p
		check(position!=Vector3.INF,"raw lands within actual reachable center")
		if position!=Vector3.INF:kitchen.cooks[actor].position=position
		check(kitchen.flight.pick(actor,info.id),"actual pickup of thrown ingredient")
	elif info.station!=&"":
		await use_now(info.station,actor)
	check(kitchen.state.held_item(actor)==info.item,"received exact raw ingredient")
func chop_to_tray(actor:int,board:StringName,tray:StringName)->void:
	await use_now(board,actor,kitchen.state.rules.chop_time)
	await use_now(board,actor)
	await use_now(tray,actor)
func make_pizza(actor:int,source_actor:int,extra:StringName,number:int,game:Game,dir:String)->void:
	var tray:=&"tray" if number==0 else &"tray_2"
	var oven:=&"oven" if number==0 else &"oven_2"
	# Bring a topping back from the real outside island before combining.
	if extra!=&"":
		await go_ferry(actor,true)
		await use_now(extra,actor)
		await stage_on_dock(&"ferry_south",actor,false)
		check(kitchen.state.slots[&"ferry_south"].item!=Item.EMPTY,"raw topping placed on actual moving counter")
		await go_ferry(actor,false)
		await stage_on_dock(&"ferry_south",actor,true)
		await chop_to_tray(actor,&"prep_2",tray)
	# Dough, cheese and tomato all use the actual downhill throw mechanic.
	# Solo batches the three ingredients on the reachable middle floor,
	# then traverses the real one-way gate once rather than three times.
	var raw_batch:Array[Dictionary]=[]
	if actor==source_actor and kitchen.cooks[actor].position.x>-7.5:await go_gate(actor,false)
	for pair in [[&"dough",-1.18],[&"tomato",0.0],[&"cheese",1.18]]:
		var raw:=await ground_throw(source_actor,pair[0],pair[1],game,dir)
		if actor==source_actor:raw_batch.append(raw)
		else:
			await receive_raw(actor,raw)
			await chop_to_tray(actor,&"prep",tray)
	if actor==source_actor:
		await go_gate(actor,true)
		for raw in raw_batch:
			await receive_raw(actor,raw)
			await chop_to_tray(actor,&"prep",tray)
	# Finite plate and raw pizza tray ride the two actual moving counters.
	if kitchen.state.slots[&"plates_2"].stack>0:
		await use_now(&"plates_2",actor)
	else:
		await use_now(&"work_3",actor)
	check(kitchen.state.held_item(actor)==Item.PLATE,"actual clean plate before ride")
	await stage_on_dock(&"ferry_south",actor,true)
	await use_now(tray,actor)
	var raw_pizza:int=kitchen.state.held_item(actor)
	check(raw_pizza in [Item.BASE_7,Item.BASE_15,Item.BASE_23],"canonical assembled raw tray")
	await stage_on_dock(&"ferry_north",actor,true)
	check(kitchen.state.slots[&"ferry_south"].item==Item.PLATE and kitchen.state.slots[&"ferry_north"].item==raw_pizza,"both independent counters loaded")
	game._refresh_hud();await snap(dir,"cargo_%s_%d"%[actor!=source_actor,number])
	await go_ferry(actor,true)
	check(kitchen.state.slots[&"ferry_south"].item==Item.PLATE and kitchen.state.slots[&"ferry_north"].item==raw_pizza,"both riders retain food after real trip")
	await stage_on_dock(&"ferry_north",actor,false)
	await use_now(oven,actor)
	await stage_on_dock(&"ferry_south",actor,false)
	check(position_in_region(actor,Vector3(8.26,.025,1.18)),"wait on bank while oven runs")
	var duration:=maxf(0,kitchen.state.rules.bake_time-kitchen.state.slots[oven].timer)+.03
	await wait_for(kitchen.state.elapsed+duration)
	await use_now(oven,actor)
	var dish:=Item.PIZZA_DISH if extra==&"" else Item.SALAMI_PIZZA_DISH if extra==&"sausage" else Item.CHICKEN_PIZZA_DISH
	check(kitchen.state.held_item(actor)==dish,"actual baked pizza on clean plate")
	await go_ferry(actor,false)
	await go_gate(actor,false)
	# Wait for the actual scheduled matching order rather than substituting
	# a ticket. Existing timer and patience remain unchanged.
	for i in 100:
		if kitchen.state.matching_order(dish)>=0:break
		await wait_for(kitchen.state.elapsed+1.0)
	var before:=kitchen.state.served
	await use_now(&"hatch" if number==0 else &"hatch_2",actor)
	check(kitchen.state.served==before+1,"real scheduled pizza accepted")
	deliveries+=1
	game._refresh_hud();await snap(dir,"served_%s_%d"%[actor!=source_actor,number])
	await use_now(&"returns",actor)
	await use_now(&"sink",actor);await use_now(&"sink",actor,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==number+1,"real washed finite plate")
	if number==0:
		await use_now(&"drain",actor);await go_gate(actor,true);await use_now(&"work_3",actor)
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await super.snap(dir,name)
	print("PIZZA_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run():
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	TranslationServer.set_locale("zh_CN")
	for message in ["Take dough","Take cheese","Take sausage","Pick up pizza base"]:
		check(tr(message)!=message,"localized real pizza interaction "+message)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(15);game._select_level(12);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false)
	ferry=kitchen.get_node("World/Motion/Ferry")
	check(kitchen.scene_file_path.ends_with("/level_13/kitchen.tscn"),"actual display level16")
	await physics_frame
	var union:Dictionary={}
	for t in [0.0,1.0,1.6,2.0,2.6,3.6,4.6,6.0,6.8,7.8,8.8,9.2,10.0]:
		kitchen.motion.seek(t);await physics_frame
		for at in [Vector3(-9.44,.025,0),Vector3(0,.025,1.18),Vector3(10.03,.025,0)]:
			regions[1]=grid_region(at);collect_approaches(1)
			for id in kitchen.stations:
				if not approaches[id].is_empty():union[id]=true
			if t==0.0 and at.x==0.0:
				print("PIZZA route ferry/prep/tray ",route(&"ferry_south",&"prep_2",1),"/",route(&"prep_2",&"tray_2",1))
				check(route(&"ferry_south",&"prep_2",1)<9999 and route(&"prep_2",&"tray_2",1)<9999,"actual reachable prep routes")
			if t==4.6 and at.x>9.0:
				print("PIZZA route ferry/oven ",route(&"ferry_south",&"oven_2",1))
				check(route(&"ferry_south",&"oven_2",1)<9999,"actual reachable oven")
	check(union.size()==37 and kitchen.stations.size()==37,"all37 actual targets across phases")
	print("PIZZA UNION ",union.size())
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	check(ferry.dock_state==ferry.Dock.CENTER,"initial dock and color")
	report_tip(game,"高台到中岛");await snap(dir,"gate")
	kitchen.cooks[1].position=Vector3(-10.62,.025,-1.18)
	kitchen.cooks[2].position=Vector3(1.18,.025,1.18)
	report_tip(game,"到达中岛");await snap(dir,"dock")
	await wait_for(1.2);check(ferry.dock_state==ferry.Dock.LEAVE_CENTER,"actual warning")
	report_tip(game,"即将离开");await snap(dir,"warning")
	await wait_for(2.6);check(ferry.dock_state==ferry.Dock.MOVING,"actual movement")
	report_tip(game,"移动中");await snap(dir,"moving")
	await wait_for(4.6);check(ferry.dock_state==ferry.Dock.BAKEHOUSE,"actual bakery dock")
	report_tip(game,"到达烤房");await snap(dir,"bakery")
	await wait_for(9.3)
	kitchen.cooks[1].position=kitchen.spawns[1].position
	report_tip(game,"中岛到高台");await snap(dir,"gate_reverse")
	await wait_for(205.0)
	kitchen.cooks[2].position=Vector3(1.18,.025,1.18)
	check(kitchen.state.orders.size()==4,"actual four live tickets")
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	await process_frame;await process_frame
	check(panel.visible and panel.get_node("Text").text==kitchen.phase_tip(),"local ferry phase survives full tickets")
	var cards:=0
	for card in game.hud.cards:
		if not card.visible:continue
		cards+=1
		check(not panel.get_global_rect().intersects(card.get_global_rect()),"real coach avoids full ticket card")
	check(cards==4,"four actual visible ticket cards")
	await snap(dir,"full_tickets")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		var actor:=2 if duo else 1
		await make_pizza(actor,1,&"",0,game,dir)
		if failures>0:break
		await make_pizza(actor,1,&"sausage" if duo else &"chicken",1,game,dir)
		print("PIZZA actual ",duo," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," score=",kitchen.state.score," elapsed=",kitchen.state.elapsed," trips=",trips," gates=",gates," throws=",throws)
		if failures>0:break
	print("WORLD16 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
