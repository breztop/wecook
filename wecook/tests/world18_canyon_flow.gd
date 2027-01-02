extends "res://tests/world12_storm_flow.gd"
const FoodPass:=preload("res://kitchen/rules/food_pass.gd")
var shuttle:Node3D
var crossing_count:=0
var bypass_count:=0
var handoffs:=0
var directory:=""
func quadrant(at:Vector3)->Vector2i:
	return Vector2i(-1 if at.x<0 else 1,-1 if at.z<0 else 1)
func bank(actor:int,zone:Vector2i)->Dictionary:
	var region:=grid_region(kitchen.cooks[actor].position)
	for cell in region.keys():
		if quadrant(Vector3(cell.x*.59,0,cell.y*.59))!=zone or absi(cell.x)<=3:region.erase(cell)
	return region
func set_cell(actor:int,p:Vector3,zone:Vector2i)->bool:
	var region:=bank(actor,zone)
	var cell:=Vector2i(roundi(p.x/.59),roundi(p.z/.59))
	if not region.has(cell):return false
	kitchen.cooks[actor].position=Vector3(cell.x*.59,.025,cell.y*.59)
	kitchen.cooks[actor].velocity=Vector3.ZERO
	return true
func wait_until(t:float)->void:
	kitchen.advance_work(maxf(0.0,t-kitchen.state.elapsed),{})
	kitchen.refresh_world();await physics_frame
func go(actor:int,to:Vector2i)->void:
	var from:=quadrant(kitchen.cooks[actor].position)
	if from.y!=to.y:
		check(not kitchen.co_op,"only solo uses original rim bypass")
		if kitchen.co_op:return
		var start:=Vector3(from.x*8.26,.025,from.y*1.18)
		check(set_cell(actor,start,from),"connected approach to original solo rim")
		await physics_frame
		check(await walk_to(actor,func():return Vector3(from.x*8.26,.025,to.y*1.18),2.5),"real continuous solo bypass")
		check(not kitchen.fallen(actor),"bypass keeps chef supported")
		bypass_count+=1
		from.y=to.y
	if from.x==to.x:return
	var z:float=from.y*2.95
	check(set_cell(actor,Vector3(from.x*2.36,.025,z),from),"connected cart boarding approach")
	var desired:=0 if from.y<0 else 1
	for i in range(150):
		var status:Dictionary=shuttle.timeline(kitchen.state.elapsed)
		if status.stopped and status.dock==desired and status.remaining>2.5:break
		await wait_until(kitchen.state.elapsed+.2)
	var status:Dictionary=shuttle.timeline(kitchen.state.elapsed)
	check(status.stopped and status.dock==desired and status.remaining>2.5,"real safe crossing window")
	await physics_frame
	check(await walk_to(actor,func():return Vector3(0,.025,z),1.7),"real continuous cart midpoint")
	check(kitchen.motion.support(kitchen.cooks[actor].position)==shuttle,"actual cart supports chef")
	if crossing_count<2:await snap(directory,"cross_%d"%crossing_count)
	check(await walk_to(actor,func():return Vector3(to.x*2.36,.025,z),1.7),"real continuous exit from cart")
	check(not kitchen.fallen(actor) and quadrant(kitchen.cooks[actor].position)==to,"actual chef arrives other bank")
	crossing_count+=1
func use_on(actor:int,id:StringName,zone:Vector2i,work:=0.0)->void:
	await go(actor,zone)
	regions[actor]=bank(actor,zone)
	collect_approaches(actor)
	check(not approaches[id].is_empty(),"real available approach "+str(id))
	if not approaches[id].is_empty():use_connected(id,actor,work)
func check_inventory()->void:
	var trays:=0
	var ovens:=0
	for slot in kitchen.state.slots.values():
		if slot.kind==State.Kind.PIZZA_TRAY:
			trays+=1;check(slot.item==Item.TRAY_0,"finite actual tray initially empty")
		if slot.kind==State.Kind.OVEN:ovens+=1
	check(trays==2 and ovens==2 and kitchen.state.rules.plate_stock==2,"two original trays/ovens/plates")
func bake_two(duo:bool,game:Game)->void:
	var north:=1 if kitchen.cooks[1].position.z<0 else 2
	var south:=3-north if duo else north
	if not duo:north=1;south=1
	var nw:=Vector2i(-1,-1);var sw:=Vector2i(-1,1)
	var ne:=Vector2i(1,-1);var se:=Vector2i(1,1)
	# Two genuine trays simultaneously receive ingredients, no injected food.
	for index in [0,1]:
		var tray:=&"work_14" if index==0 else &"work"
		var board:=&"prep" if index==0 else &"prep_2"
		for key in ([&"dough",&"tomato",&"cheese"] if index==0 else [&"dough",&"tomato",&"cheese",&"sausage"]):
			await use_on(north,key,nw)
			var item:=kitchen.state.held_item(north)
			await use_on(north,&"work_9",nw)
			await use_on(south,&"work_9",sw)
			check(kitchen.state.held_item(south)==item,"raw stock exchanged through real divider")
			if duo:handoffs+=1
			await use_on(south,board,sw,kitchen.state.rules.chop_time)
			await use_on(south,board,sw)
			await use_on(south,tray,sw)
		check(kitchen.state.slots[tray].item==(Item.BASE_7 if index==0 else Item.BASE_15),"actual canonical assembled pizza tray")
	await snap(directory,"two_trays_%s"%duo)
	for index in [0,1]:
		var tray:=&"work_14" if index==0 else &"work"
		var oven:=&"oven" if index==0 else &"oven_2"
		await use_on(south,tray,sw)
		await use_on(south,&"work_16",se)
		await use_on(north,&"work_16",ne)
		if duo:handoffs+=1
		await use_on(north,oven,ne)
		await use_on(south,&"plates" if index==0 else &"plates_2",se)
		await use_on(south,&"work_17",se)
		await use_on(north,&"work_17",ne)
		await wait_until(kitchen.state.elapsed+maxf(0.0,kitchen.state.rules.bake_time-kitchen.state.slots[oven].timer)+.03)
		await use_on(north,oven,ne)
		var dish:=Item.PIZZA_DISH if index==0 else Item.SALAMI_PIZZA_DISH
		check(kitchen.state.held_item(north)==dish and kitchen.state.slots[oven].item==Item.TRAY_0,"real baked pizza on clean plate, empty tray stays")
		await use_on(north,&"work_16",ne)
		await use_on(south,&"work_16",se)
		if duo:handoffs+=1
		for i in 180:
			if kitchen.state.matching_order(dish)>=0:break
			await wait_until(kitchen.state.elapsed+.5)
		var before:=kitchen.state.served
		await use_on(south,&"hatch",se)
		check(kitchen.state.served==before+1,"actual matching scheduled pizza served")
		game._refresh_hud();await snap(directory,"served_%s_%d"%[duo,index])
		await use_on(south,&"returns",se)
		await use_on(south,&"sink",se)
		await use_on(south,&"sink",se,kitchen.state.rules.wash_time)
		check(kitchen.state.plates_washed==index+1,"real finite plate wash")
		await use_on(north,oven,ne)
		check(kitchen.state.held_item(north)==Item.TRAY_0,"actual empty used tray recovered")
		await use_on(north,&"work_17",ne)
		await use_on(south,&"work_17",se)
		if duo:handoffs+=1
		await use_on(south,tray,sw)
		check(kitchen.state.slots[tray].item==Item.TRAY_0,"same tray returned to original prep counter")
	print("CANYON ",duo," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," score=",kitchen.state.score," elapsed=",kitchen.state.elapsed," cross=",crossing_count," bypass=",bypass_count," handoff=",handoffs)
	check(kitchen.state.served==2 and kitchen.state.plates_washed==2 and kitchen.state.food_burned==0,"two real recipes returned both trays and cleaned both plates")
func check_arrows(t:float)->void:
	kitchen.motion.seek(t)
	var status:Dictionary=shuttle.timeline(t)
	check(shuttle.get_node("Floor").collision_layer==int(status.stopped),"actual cart collision matches phase")
	for entry in kitchen.motion.dock_arrows:
		var open:bool=status.stopped and status.dock==entry.dock
		var color:Color=shuttle.SIGNAL_READY if open else shuttle.SIGNAL_CLOSED
		if open and shuttle.warning_active(status):color=shuttle.SIGNAL_RED if shuttle.warning_lit(status) else shuttle.SIGNAL_DARK
		for arrow in entry.arrows:
			check(arrow.material_override.albedo_color==color,"physical cue follows original timetable and lamps")
func render_ab()->void:
	var originals:Array[MeshInstance3D]=[]
	var batches:Array[MultiMeshInstance3D]=[]
	for rim in [kitchen.motion.get_node("WestRim"),kitchen.motion.get_node("EastRim")]:
		for mesh in rim.find_children("*","MeshInstance3D",true,false):
			if not mesh.visible:originals.append(mesh)
		for mesh in rim.find_children("*","MultiMeshInstance3D",true,false):
			batches.append(mesh)
	check(originals.size()==32 and batches.size()==4,"only repeated cliff strip instances grouped")
	for enabled in [false,true]:
		for mesh in originals:mesh.visible=not enabled
		for mesh in batches:mesh.visible=enabled
		await snap(directory,"rim_ab_%s"%enabled)
		print("RIM A/B ",enabled," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run():
	var args:=OS.get_cmdline_user_args()
	directory=args[0] if not args.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	for key in ["Pick up dough","Pick up cheese","Pick up sausage"]:
		check(tr(key)!=key,"localized real handoff pickup")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(17);game._select_level(14);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(game._level_index==14 and kitchen.scene_file_path.ends_with("/level_15/kitchen.tscn"),"actual displayed level18")
	shuttle=kitchen.motion.shuttle
	check_inventory()
	var union:Dictionary={}
	var depart:float=shuttle.dwell[0]
	for t in [0.0,depart-2.75,depart-.01,depart+.75,depart+1.50,depart+2.80,depart+3.01,depart+3.0+shuttle.dwell[1]-2.5]:
		check_arrows(t);await physics_frame
		for at in [Vector3(-4.72,.025,-2.95),Vector3(-4.72,.025,2.95),Vector3(4.72,.025,-2.95),Vector3(4.72,.025,2.95)]:
			regions[1]=grid_region(at);collect_approaches(1)
			for id in kitchen.stations:
				if not approaches[id].is_empty():union[id]=true
	print("CANYON reachable union ",union.size(),"/",kitchen.stations.size())
	check(union.size()==kitchen.stations.size(),"all real work stations reachable in four zones")
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	kitchen.cooks[1].position=Vector3(-2.36,.025,-2.95);kitchen.cooks[2].position=Vector3(4.72,.025,2.95)
	report_tip(game,"上侧矿车");await snap(directory,"north_ready")
	if "--ab" in args:await render_ab()
	await wait_until(depart-2.9);report_tip(game,"秒内离开");await snap(directory,"north_warning")
	# Actual food lands on the cart before departure, then is lost with it.
	kitchen.cooks[1].position=Vector3(-4.72,.025,-2.95)
	kitchen.state.hands[1]=Item.TOMATO
	var aim:=kitchen.flight.aim_path(1,Vector2.RIGHT)
	check(kitchen.motion.support(aim.target)==shuttle,"real centre cart aim")
	check(not kitchen.motion.landing_risk(aim.target,aim.station),"cart supports arrival during open window")
	check(kitchen.flight.launch(1,Vector2.RIGHT),"real ingredient thrown")
	await wait_until(depart-2.0)
	check(kitchen.flight.food.parcels.size()==1,"food genuinely grounded on cart")
	await wait_until(depart-.2)
	check(kitchen.motion.landing_risk(aim.target,aim.station),"red prediction for arriving after departure")
	var cook=kitchen.cooks[1];var before:=Vector3(0,.025,-4.0)
	cook.position=Vector3(0,.025,-4.4)
	check(not kitchen.motion.carry(cook,before,.3,false) and cook.position==before,"replica cannot be carried underground after stepping off departing deck")
	cook.position=Vector3(-2.36,.025,-2.95)
	await wait_until(depart+.1)
	check(kitchen.flight.food.parcels.is_empty(),"departure removes actual grounded raw parcel once")
	check(kitchen.motion.landing_risk(Vector3(0,0,-2.95),&"") and not kitchen.motion.landing_risk(Vector3(-2.36,0,-2.95),&""),"transit risks only unsupported target")
	report_tip(game,"下侧");await snap(directory,"transit")
	kitchen.state.hands[1]=Item.TOMATO
	kitchen.cooks[1].position=Vector3(-4.72,.025,-2.95)
	kitchen.flight.aiming[1]=true
	kitchen.flight.aim_axes[1]=Vector2.RIGHT
	kitchen.flight.render()
	check(kitchen.flight.water_risk[1] and kitchen.flight.dots[1].get_child(9).material_override.albedo_color==Color("#ff6659"),"actual red aim ring over unsupported ravine")
	game._refresh_hud();await snap(directory,"unsafe_aim")
	kitchen.cooks[1].position=Vector3(-2.05,.025,-2.95)
	kitchen.flight.render()
	check(not kitchen.flight.water_risk[1],"actual dry other bank aim not marked unsafe")
	report_tip(game,"可直投食材");await snap(directory,"safe_throw")
	kitchen.flight.aiming[1]=false
	check(kitchen.flight.launch(1,Vector2.RIGHT),"actual legal throw across closed gap")
	await wait_until(depart+.65)
	check(kitchen.flight.food.parcels.size()==1 or kitchen.state.held_item(2)==Item.TOMATO,"actual throw survives on other bank")
	kitchen.state.hands[1]=Item.EMPTY
	await wait_until(depart+3.05);kitchen.cooks[1].position=Vector3(-2.36,.025,2.95)
	report_tip(game,"下侧矿车");await snap(directory,"south_ready")
	# Four orders must not suppress the actual shuttle warning; shared HUD
	# owns placement with visible cards and score toast.
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	await wait_until(74.1)
	kitchen.cooks[1].position=Vector3(-2.36,.025,-2.95)
	game._refresh_hud();await process_frame;await process_frame
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	check(kitchen.state.orders.size()==4 and panel.visible and panel.get_node("Text").text==kitchen.phase_tip(),"full four ticket cart hint")
	var visible_cards:=0
	for card in game.hud.cards:
		if card.visible:
			visible_cards+=1
			check(not card.get_global_rect().intersects(panel.get_global_rect()),"cart coach avoids ticket")
	check(visible_cards==4,"four visible tickets")
	await snap(directory,"full_tickets")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		check_inventory()
		await bake_two(duo,game)
		if failures>0:break
	print("WORLD18 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
