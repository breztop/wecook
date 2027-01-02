extends "res://tests/world12_storm_flow.gd"
const FoodPass:=preload("res://kitchen/rules/food_pass.gd")
var crossings:=0
var throws:=0
var exchanges:=0
var bridges:Array
var capture_dir:=""
var cross_seen:Dictionary={}
func zone_at(x:float)->int:
	if x<-8.024+.001:return 0
	if x>-4.72-.001 and x<.001:return 1
	if x>3.54-.001:return 2
	return -1
func island_region(actor:int,zone:int)->Dictionary:
	var found:=grid_region(kitchen.cooks[actor].position)
	for cell in found.keys():
		if zone_at(cell.x*.59)!=zone:found.erase(cell)
	return found
func at_cell(actor:int,p:Vector3,zone:int)->bool:
	var found:=island_region(actor,zone)
	var cell:=Vector2i(roundi(p.x/.59),roundi(p.z/.59))
	if not found.has(cell):return false
	kitchen.cooks[actor].position=Vector3(cell.x*.59,.025,cell.y*.59)
	return true
func wait_to_time(t:float)->void:
	kitchen.advance_work(maxf(0.0,t-kitchen.state.elapsed),{})
	kitchen.refresh_world();await physics_frame
func use_on(id:StringName,actor:int,zone:int,work:=0.0)->void:
	await physics_frame
	regions[actor]=island_region(actor,zone)
	collect_approaches(actor)
	check(not approaches[id].is_empty(),"actual island target "+str(id))
	if not approaches[id].is_empty():use_connected(id,actor,work)
func crossing_point(deck:Node3D,side:float)->Vector3:
	return Vector3(roundf((deck.position.x+side*(deck.extent.x+.62))/.59)*.59,.025,0)
func cross_bridge(actor:int,index:int,rightward:bool)->void:
	var deck=bridges[index]
	var sign_dir:=1.0 if rightward else -1.0
	var start:=crossing_point(deck,-sign_dir);var end:=crossing_point(deck,sign_dir)
	var source:=index if rightward else index+1
	check(at_cell(actor,start,source),"real reachable bridge bank")
	var tries:=0
	while (not deck.visible or kitchen.motion.bridge_remaining(deck,kitchen.motion.clock)<2.1) and tries<60:
		await wait_to_time(kitchen.state.elapsed+.2);tries+=1
	check(deck.visible and kitchen.motion.bridge_remaining(deck,kitchen.motion.clock)>2.0,"wait for actual safe bridge window")
	kitchen.cooks[actor].velocity=Vector3.ZERO;await physics_frame
	if not cross_seen.has(index):
		check(await walk_to(actor,func():return deck.position+Vector3(0,.025,0),1.8),"real continuous movement to bridge midpoint")
		check(kitchen.motion.support(kitchen.cooks[actor].position)==deck,"actual player on supported bridge midpoint")
		await snap(capture_dir,"cross_%d"%index)
		cross_seen[index]=true
	check(await walk_to(actor,func():return end,2.5),"real continuous crossing bridge "+str(index))
	check(not kitchen.fallen(actor) and zone_at(kitchen.cooks[actor].position.x)==(index+1 if rightward else index),"arrive at real opposite bank")
	crossings+=1
func go(actor:int,zone:int)->void:
	var current:=zone_at(kitchen.cooks[actor].position.x)
	check(current>=0,"start from real bank")
	if current<0:return
	while current<zone:
		await cross_bridge(actor,current,true);current+=1
	while current>zone:
		await cross_bridge(actor,current-1,false);current-=1
func closed_throw(actor:int,index:int,rightward:bool,game:Game,dir:String)->Dictionary:
	var deck=bridges[index]
	var sign_dir:=1.0 if rightward else -1.0
	var source:=index if rightward else index+1
	var start:=crossing_point(deck,-sign_dir)
	check(at_cell(actor,start,source),"real legal straight throw position")
	for i in 60:
		if not deck.visible:break
		await wait_to_time(kitchen.state.elapsed+.2)
	check(not deck.visible,"actual bridge closed")
	var held:=kitchen.state.held_item(actor)
	var aim=kitchen.flight.aim_path(actor,Vector2(sign_dir,0))
	var end_lip:float=deck.position.x+sign_dir*deck.extent.x
	check((aim.target.x-end_lip)*sign_dir>.03 and kitchen.motion.support(aim.target)!=null,"actual closed bridge throw reaches bank")
	if throws in [0,2]:
		report_tip(game,"可直投食材")
		await snap(dir,"throw_%d"%throws)
	check(kitchen.flight.launch(actor,Vector2(sign_dir,0)),"real launch across closed bridge")
	var pid:int=kitchen.flight.food.parcels.keys().back()
	await wait_to_time(kitchen.state.elapsed+FoodPass.TIME+.03)
	check(kitchen.state.held_item(actor)==Item.EMPTY,"single released item")
	throws+=1
	return {"id":pid,"item":held,"station":aim.station}
func collect_throw(actor:int,zone:int,raw:Dictionary)->void:
	if kitchen.state.held_item(actor)==raw.item:return
	if kitchen.flight.food.parcels.has(raw.id):
		var parcel=kitchen.flight.food.parcels[raw.id]
		var best:=1.10;var position:=Vector3.INF
		for cell in island_region(actor,zone):
			var p:=Vector3(cell.x*.59,.025,cell.y*.59)
			var d:float=p.distance_to(parcel.target.slide(Vector3.UP))
			if d<best:best=d;position=p
		check(position!=Vector3.INF,"grounded food accessible on actual bank")
		if position!=Vector3.INF:kitchen.cooks[actor].position=position
		check(kitchen.flight.pick(actor,raw.id),"real receive actual thrown food")
	elif raw.station!=&"":await use_on(raw.station,actor,zone)
	check(kitchen.state.held_item(actor)==raw.item,"exact raw item received")
func chop_on_right(actor:int)->void:
	await go(actor,2)
	await use_on(&"prep_2",actor,2,kitchen.state.rules.chop_time)
	await use_on(&"prep_2",actor,2)
func stage_mid(actor:int,target:StringName)->void:
	await go(actor,1)
	await use_on(target,actor,1)
func produce_burger(duo:bool,which:int,game:Game,dir:String)->void:
	var supplier:=1
	var prep:=2 if duo else 1
	await go(supplier,0)
	# Stage bun at the middle. A real closed-bridge throw saves a round trip.
	await use_on(&"bun",supplier,0)
	var bun:=await closed_throw(supplier,0,true,game,dir)
	await go(prep,1)
	await collect_throw(prep,1,bun)
	await use_on(&"work_8",prep,1)
	var extra:Array[StringName]=[]
	if which>=1:extra.append(&"cheese")
	if which==2:extra.append(&"lettuce")
	for i in extra.size():
		await go(supplier,0)
		await use_on(extra[i],supplier,0)
		var raw:=await closed_throw(supplier,0,true,game,dir)
		await go(prep,1)
		await collect_throw(prep,1,raw)
		await chop_on_right(prep)
		await use_on(&"work" if i==0 else &"work_2",prep,2)
	# Real beef flows through both closed bridges before cutting.
	await go(supplier,0)
	await use_on(&"beef",supplier,0)
	var meat:=await closed_throw(supplier,0,true,game,dir)
	await go(prep,1);await collect_throw(prep,1,meat)
	var forward:=await closed_throw(prep,1,true,game,dir)
	await go(prep,2);await collect_throw(prep,2,forward)
	await use_on(&"prep_2",prep,2,kitchen.state.rules.chop_time)
	await use_on(&"prep_2",prep,2)
	await go(prep,1)
	if duo:
		await use_on(&"work_11",prep,1)
		await go(supplier,1)
		await use_on(&"work_11",supplier,1)
		check(kitchen.state.held_item(supplier)==Item.CUT_BEEF,"real two-cook cut beef handoff")
		exchanges+=1
	await use_on(&"pan_2",supplier if duo else prep,1)
	# Fetch a real finite plate from the right bank while the beef cooks.
	await go(prep,2)
	if kitchen.state.rack_count(kitchen.state.slots[&"plates_2"])>0:
		await use_on(&"plates_2",prep,2)
	elif kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0:
		await use_on(&"plates",prep,2)
	else:await use_on(&"drain",prep,2)
	await go(prep,1)
	await wait_to_time(kitchen.state.elapsed+maxf(0.0,kitchen.state.rules.cook_time-kitchen.state.slots[&"pan_2"].timer)+.03)
	await use_on(&"pan_2",prep,1)
	await use_on(&"work_8",prep,1)
	check(kitchen.state.held_item(prep)==Item.BURGER_DISH,"real base burger with bun")
	await go(prep,2)
	for i in extra.size():await use_on(&"work" if i==0 else &"work_2",prep,2)
	var dish:int=[Item.BURGER_DISH,Item.CHEESEBURGER_DISH,Item.GREEN_BURGER_DISH][which]
	check(kitchen.state.held_item(prep)==dish,"real requested burger variation")
	for i in 90:
		if kitchen.state.matching_order(dish)>=0:break
		await wait_to_time(kitchen.state.elapsed+1.0)
	var before:=kitchen.state.served
	await use_on(&"hatch" if which==0 else &"hatch_2",prep,2)
	check(kitchen.state.served==before+1,"real matching order served")
	game._refresh_hud();await snap(dir,"served_%s_%d"%[duo,which])
	await use_on(&"returns",prep,2);await use_on(&"sink",prep,2)
	await use_on(&"sink",prep,2,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==before+1,"actual finite plate washed")
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await super.snap(dir,name)
	print("BRIDGE_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func route(source:StringName,goal:StringName,actor:int)->int:
	var from:Dictionary={}
	for cell in approaches[source]:from[cell]=0
	var steps:=distances(from,regions[actor]);var best:=9999
	for cell in approaches[goal]:best=mini(best,steps.get(cell,9999))
	return best
func _run():
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	capture_dir=dir
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(16);game._select_level(13);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false);await physics_frame
	bridges=kitchen.motion.bridges
	check(kitchen.scene_file_path.ends_with("/level_14/kitchen.tscn"),"display 17 real scene")
	var scenery=kitchen.motion.landscape
	check(scenery.floats.size()==6 and scenery.bank.get_child_count()==3,"restored real city shore and animated water life")
	var union:Dictionary={}
	for t in [0.0,1.0,2.5,3.5,4.7,5.0,6.0,7.3,8.0,9.5]:
		kitchen.motion.seek(t);await physics_frame
		for at in [Vector3(-10.03,.025,0),Vector3(-2.36,.025,0),Vector3(6.49,.025,0)]:
			regions[1]=grid_region(at);collect_approaches(1)
			for id in kitchen.stations:
				if not approaches[id].is_empty():union[id]=true
			if t==0.0:
				check([route(&"beef",&"prep_2",1),route(&"prep_2",&"pan_2",1),route(&"pan_2",&"plates_2",1)]==[34,14,20],"original three station route costs retained")
	check(union.size()==21 and kitchen.stations.size()==21,"all21 stations visible and available during phases")
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	report_tip(game,"左桥8秒后收回");await snap(dir,"open")
	await wait_to_time(2.8);report_tip(game,"右桥");await snap(dir,"right_closed")
	await wait_to_time(7.5);report_tip(game,"左桥");await snap(dir,"left_closed")
	await wait_to_time(66.1)
	kitchen.cooks[1].position=Vector3(-8.85,.025,0)
	check(kitchen.state.orders.size()==4,"four actual live tickets")
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	await process_frame;await process_frame
	check(panel.visible and panel.get_node("Text").text==kitchen.phase_tip(),"bridge countdown persists with full tickets")
	var cards:=0
	for card in game.hud.cards:
		if not card.visible:continue
		cards+=1
		check(not panel.get_global_rect().intersects(card.get_global_rect()),"coach avoids actual ticket")
	check(cards==4,"all four visible tickets")
	await snap(dir,"full_tickets")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		await produce_burger(duo,0,game,dir)
		if failures>0:break
		await produce_burger(duo,1 if duo else 2,game,dir)
		print("BRIDGE actual ",duo," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," score=",kitchen.state.score," elapsed=",kitchen.state.elapsed," crossings=",crossings," throws=",throws," exchanges=",exchanges)
		if failures>0:break
	print("WORLD17 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
