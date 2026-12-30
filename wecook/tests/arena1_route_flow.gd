extends "res://tests/world01_pier_flow.gd"
const Arena := preload("res://modes/versus/arena_catalog.gd")
func route_to(source:StringName,hatch:StringName)->int:
	var first:Dictionary={}
	for cell in approaches[source]:first[cell]=0
	var current:=distances(first,regions[1])
	var boards:Dictionary={}
	for id in BOARD_IDS:
		for cell in approaches[id]:
			if current.has(cell):boards[cell]=current[cell]
	current=distances(boards,regions[1])
	var plates:Dictionary={}
	for cell in approaches[&"plates"]:
		if current.has(cell):plates[cell]=current[cell]
	current=distances(plates,regions[1])
	var best:=100000
	for cell in approaches[hatch]:
		if current.has(cell):best=mini(best,current[cell])
	return best

func _run()->void:
	var baseline:bool="--baseline" in OS.get_cmdline_user_args()
	kitchen=load("res://levels/level_01/kitchen.tscn" if baseline else Arena.SCENES[0]).instantiate()
	if "--previous" in OS.get_cmdline_user_args():
		kitchen.get_node("World/Stations/Work9").position=Vector3(3.54,0,-4.13)
		kitchen.get_node("World/Stations/Work10").position=Vector3(4.72,0,-4.13)
		kitchen.get_node("World/Stations/Hatch").position=Vector3(7.08,0,-2.95)
		kitchen.get_node("World/Stations/Hatch").rotation.y=-PI/2
		kitchen.get_node("World/Stations/Hatch2").position=Vector3(7.08,0,-1.77)
		kitchen.get_node("World/Stations/Hatch2").rotation.y=-PI/2
	root.add_child(kitchen)
	kitchen.start_shift(false)
	kitchen.set_physics_process(false)
	await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable %s"%id)
	print("ARENA1 routes fish=",route_steps(&"fish")," shrimp=",route_steps(&"shrimp"))
	print("ARENA1 alternate fish=",route_to(&"fish",&"hatch_2")," shrimp=",route_to(&"shrimp",&"hatch_2"))
	check(kitchen.stations.size()==30,"same interactive quantity")
	if not baseline and not "--previous" in OS.get_cmdline_user_args():
		var modes=preload("res://modes/mode_catalog.gd")
		check(modes.create(&"versus").version==3 and modes.create(&"versus_heat").version==3 and modes.create(&"versus_fry").version==3 and modes.create(&"versus_bao").version==3,"all changed race layouts use matching mode versions")
		check(route_steps(&"fish")==12 and route_steps(&"shrimp")==10,"actual north service route shortened")
		check((kitchen.stations[&"hatch_2"].position-kitchen.stations[&"hatch"].position).is_equal_approx(Vector3(1.18,0,0)),"two-section serving trim aligns with both physical hatches")
		chop(&"fish",&"prep",1)
		use_connected(&"plates",1)
		use_connected(&"hatch",1)
		kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
		chop(&"shrimp",&"prep_3",1)
		use_connected(&"plates",1)
		use_connected(&"hatch_2",1)
		check(kitchen.state.served==2,"both alternating dishes")
	print("ARENA1 layout ",checks," checks ",failures," failures")
	kitchen.free()
	quit(int(failures>0))
