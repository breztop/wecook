extends "res://tests/world01_pier_flow.gd"
const Arena := preload("res://modes/versus/arena_catalog.gd")
func route(ids:Array)->int:
	var current:Dictionary={}
	for c in approaches[ids[0]]:current[c]=0
	for id in ids.slice(1):
		var d:=distances(current,regions[1])
		current={}
		for c in approaches[id]:
			if d.has(c): current[c]=d[c]
		if current.is_empty():return 100000
	var best:=100000
	for n in current.values():best=mini(best,n)
	return best
func _run()->void:
	kitchen=load(Arena.SCENES[2]).instantiate()
	var baseline:bool="--baseline" in OS.get_cmdline_user_args()
	if baseline:
		kitchen.get_node("World/Stations/Nori").position=Vector3(1.18,0,-.59)
		kitchen.get_node("World/Stations/Work4").position=Vector3(1.18,0,-4.13)
	root.add_child(kitchen)
	kitchen.start_shift(false);kitchen.set_physics_process(false)
	await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"reachable %s"%id)
	var fish:=route([&"fish",&"prep",&"plates",&"hatch"])
	var rice:=route([&"rice",&"stove",&"fish",&"prep",&"plates",&"nori",&"stove",&"hatch"])
	var wash:=route([&"hatch",&"returns",&"sink",&"drain",&"fish"])
	var staged:=route([&"fish",&"prep",&"work_4"])
	var alternate:=route([&"rice",&"stove",&"plates",&"stove",&"nori",&"fish",&"prep",&"hatch"])
	print("ARENA3 physical grid fish=",fish," sushi=",rice," wash=",wash," staged fish=",staged," rice-first route=",alternate)
	check(fish==8 and rice==(22 if baseline else 18) and wash==10,"shorter fish and sushi route, wash preserved")
	if not baseline:
		check(kitchen.state.slots[&"work_4"].kind==State.Kind.COUNTER and kitchen.state.slots[&"nori"].stock==Item.NORI,"counter and rice garnish keep actual station identity")
	check(kitchen.stations.size()==28,"28 stations retained")
	print("ARENA3 ROUTES ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
