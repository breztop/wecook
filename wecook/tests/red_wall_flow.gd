extends "res://tests/conveyor_large_flow.gd"
## World 46: the north and south kitchens are intentionally divided. Sample
## whole chef clearance at deck and wall edges rather than a bare centerline.
const EXCHANGES := [&"bench_2",&"bench_3",&"work",&"bench_5",&"bench_6"]

func reachable(room: Kitchen,start:Vector3)->Dictionary:
	var origin:=Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue:Array[Vector2i]=[origin]
	var found:Dictionary={origin:true}
	var tested:Dictionary={origin:true}
	var i:=0
	while i<queue.size():
		var here:=queue[i];i+=1
		for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next:Vector2i=here+step
			if tested.has(next):continue
			tested[next]=true
			var p:=Vector3(next.x*.59,0,next.y*.59)
			var safe:=room.flight._clear(p)
			for delta in [Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not room.motion.support(p+delta):safe=false
			if safe:
				found[next]=true;queue.append(next)
	return found

func targets_for(actor:int)->Dictionary:
	var targets:Dictionary={}
	for cell in regions[actor]:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		for station in kitchen.stations.values():
			if station.horizontal_offset(at).length()>kitchen.REACH:continue
			kitchen.cooks[actor].position=at
			kitchen.cooks[actor].face((station.position-at).slide(Vector3.UP).normalized())
			if kitchen.target_for(kitchen.cooks[actor])==station.station_id:targets[station.station_id]=true
	return targets

func handoff(id:StringName,from:int,to:int,item:Item)->void:
	check(kitchen.state.held_item(from)==item,"expected exchange item")
	use_connected(id,from)
	check(kitchen.state.slots[id].item==item and kitchen.state.held_item(from)==Item.EMPTY,"set down exactly one item")
	use_connected(id,to)
	check(kitchen.state.held_item(to)==item and kitchen.state.slots[id].item==Item.EMPTY,"other player collects exactly one item")

func chop(stock:StringName,board:StringName,actor:int)->void:
	use_connected(stock,actor)
	use_connected(board,actor,kitchen.state.rules.chop_time)
	use_connected(board,actor)

func fish()->void:
	chop(&"fish",&"prep",1)
	use_connected(&"steam",1)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",1)
	use_connected(&"steam",1)
	check(kitchen.state.held_item(1)==Item.STEAMED_FISH_DISH,"steamed fish")
	use_connected(&"hatch",1)
	check(kitchen.state.served==1,"north hatch accepts actual fish")

func dumpling(stock:StringName,cut:Item,raw:Item,dish:Item,actor:int,order_time:float,plate_rack:StringName,south_hatch:=false)->void:
	kitchen.advance_work(maxf(0.0,order_time-kitchen.state.elapsed),{})
	use_connected(&"flour",1)
	handoff(&"bench_2",1,2,Item.FLOUR)
	use_connected(&"mixer",2)
	chop(stock,&"prep_2" if actor==1 else &"prep_3",actor)
	if actor==1:handoff(&"bench_3",1,2,cut)
	use_connected(&"mixer",2)
	kitchen.advance_work(kitchen.state.rules.mix_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"mixer",2)
	check(kitchen.state.held_item(2)==raw,"canonical dumpling mixing")
	handoff(&"bench_5",2,1,raw)
	use_connected(&"steam_2",1)
	check(kitchen.state.held_item(1)==Item.BOWL,"empty mixing bowl retained")
	handoff(&"bench_3",1,2,Item.BOWL)
	use_connected(&"mixer",2)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{})
	kitchen.refresh_world()
	if plate_rack in [&"plates_3",&"plates_4"]:
		use_connected(plate_rack,2)
		handoff(&"work",2,1,Item.PLATE)
	else:use_connected(plate_rack,1)
	use_connected(&"steam_2",1)
	check(kitchen.state.held_item(1)==dish,"steam and plate canonical dumpling")
	if south_hatch:
		handoff(&"bench_6",1,2,dish)
		use_connected(&"hatch_2",2)
	else:use_connected(&"hatch",1)

func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_43/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.cooks[actor].position)
	var north:=targets_for(1)
	var south:=targets_for(2)
	print("WORLD46 north/south safe cells ",regions[1].size(),"/",regions[2].size()," targets ",north.size(),"/",south.size()," stations ",kitchen.stations.size())
	for cell in regions[1]:check(not regions[2].has(cell),"separated kitchen regions")
	for key in EXCHANGES:
		check(north.has(key) and south.has(key),"both cooks reach exchange "+key)
	check(north.has(&"hatch"),"north serving window reachable")
	check(south.has(&"hatch_2") and south.has(&"hatch_3"),"south serving windows reachable")
	check(not north.has(&"mixer") and not south.has(&"steam"),"distinct production roles")
	kitchen.set_view(0);kitchen.set_zoom(3)
	for station in kitchen.stations.values():
		check(north.has(station.station_id) or south.has(station.station_id),"actual target "+station.station_id)
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
	# Physical movement, rather than a graph only, verifies the formerly
	# boxed-in northern hatch and the continuous divider.
	kitchen.cooks[1].position=Vector3(0,.025,-2.36)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	check(await walk_to(1,func():return Vector3(7.08,0,-2.36),2.7),"walk eastern aisle")
	check(await walk_to(1,func():return Vector3(7.08,0,-3.54),1.0),"walk to north hatch")
	kitchen.cooks[1].face(Vector3.RIGHT)
	check(kitchen.target_for(kitchen.cooks[1])==&"hatch","actual arrival targets hatch")
	kitchen.cooks[1].position=Vector3(0,.025,-1.77)
	kitchen.cooks[1].velocity=Vector3.ZERO
	await physics_frame
	for i in 90:tick(1,Vector2.DOWN)
	check(kitchen.cooks[1].position.z < -.55 and not kitchen.fallen(1),"physical divider prevents crossing")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	fish()
	dumpling(&"beef",Item.CUT_BEEF,Item.RAW_BEEF_DUMPLINGS,Item.BEEF_DUMPLINGS_DISH,1,23.01,&"plates_2")
	check(kitchen.state.served==2,"beef order served")
	dumpling(&"carrot",Item.CUT_CARROT,Item.RAW_CARROT_DUMPLINGS,Item.CARROT_DUMPLINGS_DISH,2,46.01,&"plates_3",true)
	check(kitchen.state.served==3,"carrot order served across divider")
	dumpling(&"shrimp",Item.CUT_SHRIMP,Item.RAW_SHRIMP_DUMPLINGS,Item.SHRIMP_DUMPLINGS_DISH,2,69.01,&"plates_4")
	check(kitchen.state.served==4,"shrimp order served")
	# Four finite plates are depleted. Cleaning needs the other cook.
	use_connected(&"returns",1)
	var dirty: int = kitchen.state.dirty_hands.get(1,0)
	check(dirty==4,"all four dishes returned as a finite stack")
	handoff(&"bench_6",1,2,Item.DIRTY_PLATES)
	check(kitchen.state.dirty_hands.get(2,0)==dirty,"dirty plate stack preserved during handoff")
	use_connected(&"sink",2)
	use_connected(&"sink",2,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed>0,"actual plate wash across divider")
	use_connected(&"drain",2)
	check(kitchen.state.held_item(2)==Item.PLATE,"clean plate recovered")
	print("WORLD46_RED_WALL ",checks," checks ",failures," failures; served=",kitchen.state.served)
	kitchen.free()
	quit(int(failures>0))
