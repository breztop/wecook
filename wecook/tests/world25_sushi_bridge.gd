extends "res://tests/red_wall_flow.gd"
## Real two-pier connected access, full-body bridge and shared recipe workflow.
func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_22/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var actual:=targets_for(actor)
		print("WORLD25 P",actor," safe ",regions[actor].size()," targets ",actual.size(),"/",kitchen.stations.size())
		for station in kitchen.stations.values():check(actual.has(station.station_id),"P%d target %s"%[actor,station.station_id])
	# Only the actual seams receive floating point tolerance, water remains water.
	for x in [-.59,.59]:
		for z in [0.0,.59,1.18]:
			check(kitchen.motion.support(Vector3(x,0,z))!=null,"supported exact bridge seam")
	for p in [Vector3(0,0,-1.18),Vector3(0,0,2.36),Vector3(0,0,4.13)]:
		check(kitchen.motion.support(p)==null,"open water remains unsupported")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	kitchen.cooks[1].position=Vector3(-2.36,.025,0)
	kitchen.cooks[2].position=Vector3(2.36,.025,1.18)
	await physics_frame
	var ends:=[Vector3(2.36,0,0),Vector3(-2.36,0,1.18)]
	var done:=[false,false]
	for f in 240:
		for actor in [1,2]:
			var delta:Vector3=ends[actor-1]-kitchen.cooks[actor].position
			delta.y=0
			done[actor-1]=delta.length()<.14
			kitchen.drive_actor(actor,Vector2.ZERO if done[actor-1] else Vector2(delta.x,delta.z).limit_length(),1.0/60.0)
		if done.all(func(v):return v) or kitchen.fallen(1) or kitchen.fallen(2):break
		await physics_frame
	check(done.all(func(v):return v) and not kitchen.fallen(1) and not kitchen.fallen(2),"two actual chefs cross opposite ways")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	# P1 catches and rinses; P2 boils and plates. Nothing is synthesized by the test.
	for meal in 3:
		var source:=&"shrimp" if meal==1 else &"fish"
		var cut:=Item.CUT_SHRIMP if meal==1 else Item.CUT_FISH
		kitchen.advance_work(maxf(0,float(kitchen.state.rules.order_schedule[meal].x)+.01-kitchen.state.elapsed),{})
		if meal==2:
			use_connected(&"rice",2)
			use_connected(&"stove",2)
		use_connected(source,1)
		use_connected(&"rinse",1)
		use_connected(&"rinse",1,State.RINSE_TIME)
		use_connected(&"rinse",1)
		use_connected(&"prep",1,kitchen.state.rules.chop_time)
		use_connected(&"prep",1)
		handoff(&"prep_right_bench",1,2,cut)
		use_connected(&"plates",2)
		if meal==2:
			use_connected(&"nori",2)
			kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer+.01),{})
			kitchen.refresh_world()
			use_connected(&"stove",2)
		use_connected(&"hatch",2)
		check(kitchen.state.served==meal+1,"actual scheduled dish %d"%meal)
	check(kitchen.state.served>=kitchen.state.rules.minimum_deliveries,"original minimum reached")
	print("WORLD25_SUSHI ",checks," checks ",failures," failures; served=",kitchen.state.served)
	kitchen.free();quit(int(failures>0))
