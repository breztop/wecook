extends "res://tests/red_wall_flow.gd"
const CORNERS := [&"bench",&"bench_7",&"bench_10",&"bench_28",&"bench_32",&"bench_39"]

func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_35/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var actual:=targets_for(actor)
		check(regions[actor].size()==129 and actual.size()==55,"repaired connected grid and actual target count")
		print("WORLD38 P",actor," connected ",regions[actor].size()," actual ",actual.size(),"/",kitchen.stations.size())
		for station in kitchen.stations.values():
			check(actual.has(station.station_id),"real target P%d %s"%[actor,station.station_id])
	check(regions[1]==regions[2],"two cooks share original connected chain")
	check(kitchen.stations.size()==55,"all 55 workstations retained")
	check(kitchen.motion.tracks.size()==1 and kitchen.motion.tracks[0].size()==13,"original 13-stop belt retained")
	check(kitchen.state.rules.duration==394 and kitchen.state.rules.order_schedule.size()==16 and kitchen.state.rules.plate_stock==4,"original time, tickets and finite plates preserved")
	check(kitchen.motion.support(Vector3(0,0,0))==null,"open center remains water")
	kitchen.set_view(0);kitchen.set_zoom(3)
	for station in kitchen.stations.values():
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
	check(kitchen.motion.belt_surface_material!=null,"running belt shares one material")
	kitchen.motion.seek(.49)
	check(is_equal_approx(kitchen.motion.belt_surface_material.get_shader_parameter("belt_clock"),.49),"visual ribs follow shift clock")
	kitchen.motion.seek(2.70)
	check(is_zero_approx(kitchen.motion.belt_surface_material.get_shader_parameter("belt_clock")),"clock repeats at exact transfer tick")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	check(await walk_to(1,func():return Vector3(-1.77,0,-3.54),1.2),"P1 moves north into cooking aisle")
	check(await walk_to(1,func():return Vector3(-8.85,0,-3.54),3.5),"P1 physically reaches newly opened west corner aisle")
	kitchen.cooks[1].face(Vector3.FORWARD)
	check(kitchen.target_for(kitchen.cooks[1])==&"bench","original corner selectable on arrival")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	use_connected(&"bun",1)
	var from:=1
	for corner in CORNERS:
		handoff(corner,from,3-from,Item.BUN)
		from=3-from
	check(kitchen.state.held_item(1)==Item.BUN,"six recovered corner handoffs retain one bun")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	check_belts()
	burger()
	print("WORLD38_FLOW ",checks," checks ",failures," failures; served=",kitchen.state.served)
	kitchen.free()
	quit(int(failures>0))
