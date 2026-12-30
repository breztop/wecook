extends "res://tests/arena3_route_flow.gd"

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	kitchen=load(Arena.SCENES[3]).instantiate()
	if "--baseline" in args:
		kitchen.get_node("World/Stations/Lesson_waste").position=Vector3(-3.54,0,1.77)
		kitchen.get_node("World/Stations/Lesson_lesson_bench3").position=Vector3(2.36,0,1.77)
	root.add_child(kitchen)
	kitchen.start_shift(false);kitchen.set_physics_process(false)
	await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable %s"%id)
	var fries:=route([&"potato",&"prep",&"fryer",&"plates",&"fryer",&"hatch"])
	var nuggets:=route([&"chicken",&"prep_2",&"fryer_2",&"plates",&"fryer_2",&"hatch"])
	var combo:=route([&"potato",&"prep",&"fryer",&"chicken",&"prep_2",&"fryer_2",&"plates",&"fryer",&"fryer_2",&"hatch"])
	var reverse:=route([&"chicken",&"prep_2",&"fryer_2",&"potato",&"prep",&"fryer",&"plates",&"fryer_2",&"fryer",&"hatch"])
	var north_waste:=route([&"fryer",&"waste",&"fryer"])
	var south_waste:=route([&"fryer_2",&"waste",&"fryer_2"])
	var staging:=route([&"fryer_2",&"lesson_bench",&"hatch"])
	print("ARENA4 routes fries=",fries," nuggets=",nuggets," combo=",combo," reverse=",reverse," north waste=",north_waste," south waste=",south_waste," service stage=",staging," cells=",regions[1].size())
	check(kitchen.stations.size()==25 and regions[1].size()==179,"25 real stations, same connected capsule footprint")
	check(fries==8 and nuggets==10 and combo==16 and reverse==22 and staging==4,"same real single, both combo orders and service-stage route")
	check(north_waste==(12 if "--baseline" in args else 8) and south_waste==(12 if "--baseline" in args else 0),"shorter waste routes measured using actual interaction cells, not elapsed time")
	check(kitchen.state.slots[&"lesson_bench3"].kind==State.Kind.COUNTER and kitchen.state.slots[&"waste"].kind==State.Kind.TRASH,"both original station identities retained")
	print("ARENA4 ROUTES ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
