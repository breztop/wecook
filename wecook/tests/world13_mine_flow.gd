extends "res://tests/world12_storm_flow.gd"
## Physical capsule survey, plus two real recipes through the authored
## freight counter. Moving phase is always the shared kitchen clock.
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await super.snap(dir,name)
	print("MINE_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func select_side(actor:int,side:int)->void:
	regions[actor]=grid_region(Vector3(-4.72,.025,-1.18) if side<0 else Vector3(5.9,.025,0))
	if side!=0:
		for cell in regions[actor].keys():
			if cell.x*side<2:regions[actor].erase(cell)

func use_side(id:StringName,actor:int,side:int,seconds:=0.0)->void:
	select_side(actor,side)
	use_connected(id,actor,seconds)

func dock(side:int)->void:
	for i in 500:
		if kitchen.stations[&"shuttle"].position.x*side>.48:break
		kitchen.advance_work(.03,{})
	kitchen.refresh_world()
	check(kitchen.stations[&"shuttle"].position.x*side>.48,"actual freight dock")

func freight(from:int,to:int,side:int,item:int)->void:
	dock(side)
	check(kitchen.state.held_item(from)==item,"real cargo")
	use_side(&"shuttle",from,side)
	check(kitchen.state.slots[&"shuttle"].item==item and kitchen.state.held_item(from)==Item.EMPTY,"unique cargo loaded")
	dock(-side)
	use_side(&"shuttle",to,-side)
	check(kitchen.state.held_item(to)==item and kitchen.state.slots[&"shuttle"].item==Item.EMPTY,"cargo received")

func mine_dish(mushroom:bool,duo:bool,game:Game,dir:String)->void:
	var east:=2 if duo else 1
	use_side(&"rice",east,1)
	freight(east,1,1,Item.RICE)
	use_side(&"stove",1,-1)
	kitchen.advance_work(kitchen.state.rules.boil_time+.03,{})
	use_side(&"plates",1,-1);use_side(&"stove",1,-1)
	use_side(&"wrap",1,-1)
	check(kitchen.state.held_item(1)==Item.RICE_WRAP_DISH,"real rice wrap")
	freight(1,east,-1,Item.RICE_WRAP_DISH)
	use_side(&"work_12",east,1)
	if mushroom:
		use_side(&"mushroom",1,-1)
		freight(1,east,-1,Item.MUSHROOM)
	else:use_side(&"beef",east,1)
	use_side(&"prep",east,1,kitchen.state.rules.chop_time)
	use_side(&"prep",east,1);use_side(&"pan",east,1)
	kitchen.advance_work(kitchen.state.rules.cook_time+.03,{})
	use_side(&"work_12",east,1);use_side(&"pan",east,1)
	var item:=Item.MUSHROOM_WRAP_DISH if mushroom else Item.BEEF_WRAP_DISH
	check(kitchen.state.held_item(east)==item,"actual burrito")
	freight(east,1,1,item)
	if mushroom:kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{})
	use_side(&"hatch_2" if mushroom else &"hatch",1,-1)
	check(kitchen.state.served==(2 if mushroom else 1),"actual freight dinner")
	game._refresh_hud();await snap(dir,"served_%s_%s"%[duo,mushroom])
	use_side(&"returns",1,-1);freight(1,east,-1,Item.DIRTY_PLATES)
	use_side(&"sink",east,1);use_side(&"sink",east,1,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==(2 if mushroom else 1),"actual clean plate")

func check_signal(expected:int)->void:
	var bridge=kitchen.motion.get_node("SouthBridge")
	var indicator=bridge.get("signal_mesh")
	var paint=bridge.get("signal_paint")
	check(indicator!=null and indicator.is_visible_in_tree() and paint!=null and paint.albedo_color==[Color("#57ed88"),Color("#ffcc48"),Color("#ff5656")][expected],"actual independent bridge bank color "+str(expected))

func _run():
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame
	game.page.park(12);game._select_level(9);game._start_shift(true);kitchen=game.kitchen;kitchen.set_physics_process(false)
	await physics_frame
	check(kitchen.scene_file_path.ends_with("/level_10/kitchen.tscn"),"world13 real entry")
	for node_name in ["RimDecor","Work4Decor","Work9Decor"]:
		var prop:=kitchen.get_node_or_null("World/Stations/"+node_name)
		if prop!=null:check(prop is StaticBody3D and prop.is_in_group("food_blocker") and not prop is Kitchen.Station,"unusable corner remains solid scenery")
	for t in [0.0,1.5,3.0,4.5,8.5,12.0]:
		kitchen.motion.seek(t);await physics_frame
		for actor in [1,2]:
			regions[actor]=grid_region(kitchen.spawns[actor].position)
			collect_approaches(actor)
			var reached=[]
			for id in approaches:
				if not approaches[id].is_empty():reached.append(id)
			if t<8.4:check(reached.size()==kitchen.stations.size(),"all workstations on both sides when bridge open")
			else:check(reached.size()<kitchen.stations.size(),"closed bridge keeps cooperation")
			print("MINE t=",t," P",actor," region=",regions[actor].size()," reached=",reached.size()," missing=",kitchen.stations.keys().filter(func(id):return not reached.has(id)))
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	if kitchen.has_method("phase_tip"):report_tip(game,"桥面已开")
	check_signal(0)
	await snap(dir,"bridge_open")
	kitchen.advance_work(6.5,{})
	if kitchen.has_method("phase_tip"):report_tip(game,"桥面收回")
	check_signal(1)
	await snap(dir,"bridge_warning")
	kitchen.advance_work(2.1,{})
	if kitchen.has_method("phase_tip"):report_tip(game,"桥面恢复")
	check_signal(2)
	check(not kitchen.motion.support(Vector3(0,.025,4.72)),"actual retracted bridge not supported")
	await snap(dir,"bridge_closed")
	kitchen.advance_work(5.5,{})
	kitchen.cooks[1].position=Vector3(-2.36,.025,4.72)
	check(await walk_to(1,func():return Vector3(2.36,.025,4.72),4.2),"physically cross real south bridge before retraction")
	print("cross finish ",kitchen.cooks[1].position," time ",kitchen.state.elapsed)
	check(not kitchen.fallen(1),"cross safely")
	# Closing must still be a genuine hazard: the tolerance only joins
	# adjacent deck edges, never supports the 2.36m void.
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	kitchen.advance_work(8.6,{})
	kitchen.cooks[1].position=Vector3(-1.35,.025,4.72)
	for frame in 45:
		tick(1,Vector2.RIGHT)
		if kitchen.fallen(1):break
	check(kitchen.fallen(1),"actual closed bridge fall")
	kitchen.advance_work(28.2-kitchen.state.elapsed,{})
	game._refresh_hud()
	check(kitchen.state.orders.size()>=3 and kitchen.motion.get_node("SouthBridge").signal_mesh.is_visible_in_tree(),"crowded orders physical signal still visible")
	if kitchen.has_method("phase_tip"):
		check(not game.hud.get_node("Layout/LessonCoach").visible,"crowded orders remain unobstructed")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		check(kitchen.motion.get_node("SouthBridge").signal_mesh.is_visible_in_tree()==duo,"signal visibility follows actual mode")
		if not duo and kitchen.has_method("phase_tip"):report_tip(game,"中部桥常开")
		await mine_dish(false,duo,game,dir)
		await mine_dish(true,duo,game,dir)
		if failures>0:break
		if not duo:
			kitchen.cooks[1].position=Vector3(-2.36,.025,0)
			check(await walk_to(1,func():return Vector3(2.36,.025,0),4.2),"solo real middle bridge")
	print("WORLD13 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
