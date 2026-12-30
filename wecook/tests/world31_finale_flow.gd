extends "res://tests/red_wall_flow.gd"
## Verify actual interaction selection at every menu phase, not only
## proximity to a tile. Rigid scenery and tide timing remain independent.
func inspect_phase(stamp:float)->void:
	kitchen.state.elapsed=stamp
	kitchen.motion.seek(stamp)
	kitchen.refresh_world()
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var actual:=targets_for(actor)
		var active:=0
		for station in kitchen.stations.values():
			if not station.visible:continue
			active+=1
			check(actual.has(station.station_id),"phase %.1f P%d actual target %s"%[stamp,actor,station.station_id])
		print("WORLD31 ",stamp," P",actor," ",regions[actor].size()," safe cells, ",actual.size(),"/",active," targets")

func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_28/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for stamp in [0.,183.,330.]:inspect_phase(stamp)
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	# Water stays unsafe, while both bridges have a complete physical lane.
	kitchen.cooks[1].position=Vector3(-10.03,.025,-7.08)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	check(await walk_to(1,func():return Vector3(-5.31,0,-7.08),3.0),"cook physically crosses old beach bridge")
	kitchen.cooks[1].position=kitchen.spawns[1].position
	kitchen.advance_work(183.01-kitchen.state.elapsed,{})
	kitchen.cooks[2].position=Vector3(10.03,.025,7.08)
	check(await walk_to(2,func():return Vector3(5.31,0,7.08),3.0),"cook physically crosses new pool bridge")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	kitchen.advance_work(342.01,{})
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	kitchen.cooks[1].position=Vector3(1.18,.025,5.9)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	check(await walk_to(1,func():return Vector3(1.18,0,8.85),2.0),"former inaccessible pan has physical approach")
	kitchen.cooks[1].face(Vector3.BACK)
	check(kitchen.target_for(kitchen.cooks[1])==&"pan1","actual arrival targets pan1")
	# Real stock -> chop -> pan, and stock -> pot. Both cooks share the
	# existing counter and retain the canonical reusable cookware.
	use_connected(&"tomato",1)
	use_connected(&"cut1",1,kitchen.state.rules.chop_time)
	use_connected(&"cut1",1)
	check(kitchen.state.held_item(1)==Item.CUT_TOMATO,"actual tomato chopped")
	use_connected(&"pan1",1)
	use_connected(&"pasta",2)
	use_connected(&"pot1",2)
	kitchen.advance_work(11.01,{})
	kitchen.refresh_world()
	use_connected(&"pan1",1)
	check(kitchen.state.held_item(1)==Item.HOT_TOMATO,"pan on new reachable tile produces sauce")
	use_connected(&"transferc",1)
	use_connected(&"plates1",1)
	use_connected(&"transferc",1)
	check(kitchen.state.held_item(1)==Item.SAUCE_DISH,"plated sauce")
	# Move the sauce to the counter while actor 2 pours cooked pasta.
	use_connected(&"transferb",1)
	use_connected(&"transferc",1)
	check(kitchen.state.held_item(1)==Item.SKILLET,"empty skillet retained")
	use_connected(&"pan1",1)
	use_connected(&"pot1",2)
	use_connected(&"transferb",2)
	check(kitchen.state.held_item(2)==Item.POT,"empty pot retained after combining")
	use_connected(&"pot1",2)
	use_connected(&"transferb",1)
	check(kitchen.state.held_item(1)==Item.TOMATO_PASTA_DISH,"canonical two-player pasta assembled")
	use_connected(&"serve1",1)
	check(kitchen.state.served==1,"third-phase tomato pasta served")
	kitchen.free()
	print("WORLD31_FINALE ",checks," checks ",failures," failures")
	quit(int(failures>0))
