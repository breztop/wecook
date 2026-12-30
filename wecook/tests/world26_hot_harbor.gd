extends "res://tests/red_wall_flow.gd"
## Original hot-seafood kitchen: both narrow bridges stay connected and
## the deliberate water notch remains a fall hazard.
func actual_walk(actor:int,start:Vector3,end:Vector3)->bool:
	kitchen.cooks[actor].position=start+Vector3.UP*.025
	kitchen.cooks[actor].velocity=Vector3.ZERO
	await physics_frame
	return await walk_to(actor,func():return end,2.5)

func washed(source:StringName,clean:Item)->void:
	use_connected(source,1)
	use_connected(&"rinse",1)
	use_connected(&"rinse",1,State.RINSE_TIME)
	use_connected(&"rinse",1)
	check(kitchen.state.held_item(1)==clean,"canonical rinsed seafood")

func two_cook_heat(appliance:StringName,raw:Item,dish:Item)->void:
	handoff(&"bench_2",1,2,raw)
	use_connected(appliance,2)
	kitchen.advance_work(kitchen.state.heat_time(kitchen.state.slots[appliance])+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(appliance,2)
	check(kitchen.state.held_item(2)==dish,"original prepared and plated dish")
	use_connected(&"hatch",2)

func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_23/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var actual:=targets_for(actor)
		print("WORLD26 P",actor," safe ",regions[actor].size()," targets ",actual.size(),"/",kitchen.stations.size())
		for station in kitchen.stations.values():
			check(actual.has(station.station_id),"P%d target %s"%[actor,station.station_id])
	for at in [Vector3(-2.36,0,-.59),Vector3(-1.18,0,-.59),Vector3(3.54,0,.59),Vector3(4.72,0,.59)]:
		check(kitchen.motion.support(at)!=null,"exact bridge seam")
	check(kitchen.motion.support(Vector3(2.95,0,1.77))==null,"deliberate notch remains unsafe")
	for actor in [1,2]:
		kitchen.cooks[3-actor].position=Vector3(-6.49,.025,-1.18)
		var routes: Array = [[Vector3(-2.8,0,-.59),Vector3(-.7,0,-.59)],[Vector3(3.05,0,.59),Vector3(5.3,0,.59)]]
		if actor==2:routes.reverse()
		for route in routes:
			var a:Vector3=route[0] if actor==1 else route[1]
			var b:Vector3=route[1] if actor==1 else route[0]
			check(await actual_walk(actor,a,b),"real bridge crossing P%d"%actor)
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	washed(&"catch_lobster",Item.LOBSTER_RAW)
	check(await actual_walk(1,Vector3(-2.8,0,-.59),Vector3(-.7,0,-.59)) and kitchen.state.held_item(1)==Item.LOBSTER_RAW,"P1 physically carries live catch across bridge")
	two_cook_heat(&"steam",Item.LOBSTER_RAW,Item.STEAMED_LOBSTER_DISH)
	check(kitchen.state.served==1,"lobster served")
	kitchen.advance_work(maxf(0,12.01-kitchen.state.elapsed),{})
	washed(&"catch_clam",Item.CLAM_RAW)
	two_cook_heat(&"soup",Item.CLAM_RAW,Item.CLAM_SOUP_DISH)
	check(kitchen.state.served==2,"clam soup served")
	kitchen.advance_work(maxf(0,30.01-kitchen.state.elapsed),{})
	use_connected(&"scallop",1)
	two_cook_heat(&"grill",Item.SCALLOP_RAW,Item.GARLIC_SCALLOPS_DISH)
	check(kitchen.state.served==3,"scallops served")
	kitchen.advance_work(maxf(0,48.01-kitchen.state.elapsed),{})
	chop(&"squid",&"prep",1)
	two_cook_heat(&"grill_2",Item.CUT_SQUID,Item.GRILLED_SQUID_DISH)
	check(kitchen.state.served==4,"squid served")
	check(kitchen.state.served>=kitchen.state.rules.minimum_deliveries,"original minimum achieved")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	kitchen.cooks[1].position=Vector3(2.95,.025,.59)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	await physics_frame
	for i in 60:
		kitchen.drive_actor(1,Vector2.DOWN,1.0/60.0)
		if kitchen.fallen(1):break
	check(kitchen.fallen(1),"physical notch still makes chef fall")
	print("WORLD26 HOT HARBOR ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
