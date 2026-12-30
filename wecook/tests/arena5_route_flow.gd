extends "res://tests/arena5_bao_view.gd"

func route(ids:Array)->int:
	var current:Dictionary={}
	for c in approaches[ids[0]]:current[c]=0
	for id in ids.slice(1):
		var d:=distances(current,regions[1])
		current={}
		for c in approaches[id]:
			if d.has(c):current[c]=d[c]
		if current.is_empty():return 100000
	var best:=100000
	for n in current.values():best=mini(best,n)
	return best

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	kitchen=load(Arena.SCENES[4]).instantiate()
	var stations=kitchen.get_node("World/Stations")
	if "--baseline" in args:
		stations.get_node("Form").position=Vector3(-2.36,0,2.36)
		stations.get_node("Transfer").position=Vector3(0,0,-2.36)
		stations.get_node("Transfer2").position=Vector3(1.18,0,-2.36)
		stations.get_node("SteamTwo").position=Vector3(0,0,2.36)
	root.add_child(kitchen);kitchen.start_shift(false);kitchen.set_physics_process(false)
	await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable %s"%id)
	var mantou:=route([&"flour",&"mix",&"proof1",&"form",&"steam",&"plates",&"steam",&"hatch"])
	var pork:=route([&"flour",&"mix",&"proof2",&"roll",&"form",&"pork",&"prep",&"form",&"steam_2",&"plates",&"steam_2",&"hatch"])
	var mantou_alt:=route([&"flour",&"mix",&"proof2",&"form",&"steam_2",&"plates",&"steam_2",&"hatch"])
	var pork_alt:=route([&"flour",&"mix",&"proof1",&"roll",&"form",&"pork",&"prep",&"form",&"steam",&"plates",&"steam",&"hatch"])
	var fill:=route([&"form",&"pork",&"prep",&"form"])
	var wait_route:=route([&"proof1",&"flour",&"mix",&"proof2"])
	var waste_first:=route([&"steam",&"waste",&"steam"])
	var waste_second:=route([&"steam_2",&"waste",&"steam_2"])
	print("ARENA5 routes mantou=",mantou," pork=",pork," mantou alt=",mantou_alt," pork alt=",pork_alt," fill=",fill," wait=",wait_route," waste=",waste_first,"/",waste_second," cells=",regions[1].size())
	var baseline:bool="--baseline" in args
	check(kitchen.stations.size()==16 and regions[1].size()==181,"16 real fixtures and unchanged connected capsule cells")
	check(mantou==24 and mantou_alt==20 and pork==(44 if baseline else 28) and pork_alt==(48 if baseline else 36),"both mantou routes preserved and both pork routes shortened")
	check(fill==(24 if baseline else 8) and wait_route==6 and waste_first==6 and waste_second==10,"shorter form-to-filling route, parallel proof and recovery routes preserved")
	check(kitchen.state.slots[&"bench"].kind==State.Kind.COUNTER and kitchen.state.slots[&"form"].kind==State.Kind.BAO_FORM,"original station identity and rules retained")
	print("ARENA5 ROUTES ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
