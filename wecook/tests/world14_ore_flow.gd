extends "res://tests/world12_storm_flow.gd"
## Sweep the actual cart positions and connected capsule grid, then do
## full food preparation with unique transfers through both moving carts.
func region(side:int)->Dictionary:
	var found:=grid_region(Vector3(side*5.31,.025,-2.95 if side<0 else 2.95))
	for cell in found.keys():
		if cell.x*side<2:found.erase(cell)
	return found
func use_when(id:StringName,actor:int,side:int,work:=0.0,required_x:=0.0)->void:
	for attempt in 80:
		regions[actor]=region(side);collect_approaches(actor)
		if not approaches[id].is_empty() and kitchen.state.can_use(actor,id) and (required_x<=0.0 or kitchen.stations[id].position.x*side>=required_x):
			use_connected(id,actor,work)
			return
		kitchen.advance_work(.16,{})
		kitchen.refresh_world();await physics_frame
	check(false,"no real cart phase for "+str(id)+" side "+str(side))
func ferry(id:StringName,from:int,to:int,side:int,item:int)->void:
	check(kitchen.state.held_item(from)==item,"actual cargo held")
	await use_when(id,from,side,0,1.55)
	check(kitchen.state.slots[id].item==item and kitchen.state.held_item(from)==Item.EMPTY,"exact cargo on moving counter")
	var before:Vector3=kitchen.stations[id].position
	await use_when(id,to,-side,0,1.55)
	check(kitchen.state.held_item(to)==item and kitchen.state.slots[id].item==Item.EMPTY,"unique cargo received")
	check(before.distance_to(kitchen.stations[id].position)>2.0,"cart actually moves cargo across sides")
func make_wrap(chicken:bool,west:int,east:int,game:Game,dir:String)->void:
	await use_when(&"rice",west,-1)
	await use_when(&"stove",west,-1)
	kitchen.advance_work(kitchen.state.rules.boil_time+.03,{})
	await use_when(&"plates",west,-1);await use_when(&"stove",west,-1);await use_when(&"wrap",west,-1)
	check(kitchen.state.held_item(west)==Item.RICE_WRAP_DISH,"real cooked rice wrapped")
	await ferry(&"shuttle",west,east,-1,Item.RICE_WRAP_DISH)
	await use_when(&"work_12",east,1)
	await use_when(&"chicken" if chicken else &"beef",west,-1)
	await use_when(&"prep",west,-1,kitchen.state.rules.chop_time)
	await use_when(&"prep",west,-1)
	await ferry(&"shuttle_2" if chicken else &"shuttle",west,east,-1,Item.CUT_CHICKEN if chicken else Item.CUT_BEEF)
	await use_when(&"pan",east,1)
	kitchen.advance_work(kitchen.state.rules.cook_time+.03,{})
	await use_when(&"work_12",east,1);await use_when(&"pan",east,1)
	check(kitchen.state.held_item(east)==(Item.CHICKEN_WRAP_DISH if chicken else Item.BEEF_WRAP_DISH),"actual plated wrap")
	if chicken:kitchen.advance_work(maxf(0,22.01-kitchen.state.elapsed),{})
	await use_when(&"hatch_2" if chicken else &"hatch",east,1)
	check(kitchen.state.served==(2 if chicken else 1),"real delivery")
	game._refresh_hud();await snap(dir,"served_%s_%s"%[west!=east,chicken])
	await use_when(&"returns",east,1);await use_when(&"sink",east,1);await use_when(&"sink",east,1,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==(2 if chicken else 1),"real dishwashing")
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await super.snap(dir,name)
	print("ORE_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run():
	var args:=OS.get_cmdline_user_args();var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame
	game.page.park(13);game._select_level(10);game._start_shift(true);kitchen=game.kitchen;kitchen.set_physics_process(false)
	await physics_frame
	if OS.get_environment("WECOOK_DISABLE_STATIC_BATCHING")=="1":
		# Keep the same original small-prop shadow policy for the A/B render.
		preload("res://kitchen/world/kitchen_scenery.gd")._small_shadows(kitchen.get_node("World/Motion/Scenery"))
	check(kitchen.scene_file_path.ends_with("/level_11/kitchen.tscn"),"actual map 14 level")
	var seen:Dictionary={}
	for t in [0.0,1.0,2.1,3.0,4.0,5.0,6.0,7.0,8.1,9.0,10.0,11.0]:
		kitchen.motion.seek(t);await physics_frame
		for side in [-1,1]:
			regions[1]=region(side);collect_approaches(1)
			for id in approaches:
				if not approaches[id].is_empty():seen[id]=true
	check(seen.size()==kitchen.stations.size(),"all actual stations reachable during real cart cycle")
	print("ORE total reach ",seen.size(),"/",kitchen.stations.size()," missing=",kitchen.stations.keys().filter(func(id):return not seen.has(id)))
	var a=kitchen.motion.carts[0];var b=kitchen.motion.carts[1]
	for i in 240:
		var t:=i*.05
		var ax:float=a.home.x+a.offset(t).x
		var bx:float=b.home.x+b.offset(t).x
		check(absf(ax-bx)>=4.72-.0002,"actual same-rail clearance")
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	check(a.get("signal_state")==1 and b.get("signal_state")==0,"actual next departure yellow and stationary green")
	report_tip(game,"即将移动");await snap(dir,"departure")
	kitchen.advance_work(1.0,{})
	check(a.get("signal_state")==2 and b.get("signal_state")==0,"moving red signal")
	report_tip(game,"小心矿车");await snap(dir,"moving")
	kitchen.advance_work(2.0,{})
	check(a.get("signal_state")==0 and b.get("signal_state")==0,"both cars paused")
	report_tip(game,"取料交接");await snap(dir,"dock")
	# Physical push is from the authored moving cart, not teleporting
	# into an obstacle. Remain on the rails at departure.
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	var walker:=1 if kitchen.spawns[1].position.x<0 else 2
	kitchen.cooks[walker].position=Vector3(-3.0,.025,.59)
	var start:float=kitchen.cooks[walker].position.x
	for i in 150:
		tick(walker,Vector2.ZERO)
		if kitchen.fallen(walker):break
	check(kitchen.fallen(walker) or kitchen.cooks[walker].position.x>start+.3,"actual cart pushes or drops the cook")
	print("ORE push position ",kitchen.cooks[walker].position," fallen=",kitchen.fallen(walker))
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		var west:=1 if kitchen.spawns[1].position.x<0 or not duo else 2
		var east:=3-west if duo else 1
		await make_wrap(false,west,east,game,dir)
		await make_wrap(true,west,east,game,dir)
		print("ORE actual recipes ",duo," served=",kitchen.state.served," score=",kitchen.state.score," time=",kitchen.state.elapsed)
		if failures>0:break
		if not duo:
			kitchen.cooks[1].position=Vector3(-2.36,.025,2.95)
			check(await walk_to(1,func():return Vector3(2.36,.025,2.95),3.0),"solo real bridge connected")
	print("WORLD14 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
