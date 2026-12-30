extends "res://tests/world01_pier_flow.gd"
## Actual capsule reach and shortest legal interaction routes in Canal Sushi.
func sushi_route(ids:Array) -> int:
	var first := {}
	for c in approaches[ids[0]]:first[c]=0
	for id in ids.slice(1):
		var dist := distances(first, regions[1])
		first={}
		for c in approaches[id]:
			if dist.has(c):first[c]=dist[c]
		if first.is_empty():return 9999
	return first.values().min()

func _run() -> void:
	kitchen=load("res://levels/level_02/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	kitchen.start_shift(true)
	kitchen.set_physics_process(false)
	await physics_frame
	var measure:bool="--measure" in OS.get_cmdline_user_args()
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		collect_approaches(actor)
		var count:=0
		for id in approaches:
			if approaches[id].is_empty():
				print("Unreachable P",actor," ",id)
			else:count+=1
			if not measure:check(not approaches[id].is_empty(),"P%d reaches %s"%[actor,id])
		print("CANAL P",actor," ",count,"/",kitchen.stations.size()," safe cells ",regions[actor].size())
	collect_approaches(1)
	var route:=sushi_route([&"rice",&"stove",&"fish",&"prep",&"plates",&"nori",&"stove",&"hatch"])
	print("CANAL sushi route steps ",route, " x .59m")
	if not measure:
		check(route<=28,"rice and fish route short enough")
		check(kitchen.stations.size()==25,"all original stations retained")
		check(kitchen.state.rules.duration==160.0 and kitchen.state.rules.recipes.size()==1,"retain sushi introduction")
		check(kitchen.level_rules.star_scores==Vector3i(360,720,1120),"solo basic pass unchanged, challenge stars raised")
		var prior = kitchen.level_rules.duplicate()
		prior.duo=load("res://levels/shared/difficulty.tres")
		prior.star_scores=Vector3i(360,600,840)
		print("CANAL duo star scores ",prior.resolved(2).star_scores," -> ",kitchen.state.rules.star_scores)
		check(prior.resolved(2).star_scores==kitchen.state.rules.star_scores,"two-player thresholds preserved despite solo rebalance")
	if not measure:
		kitchen.start_shift(true)
		kitchen.set_physics_process(false)
		use_connected(&"rice",1)
		use_connected(&"stove",1)
		chop(&"fish",&"prep",2)
		handoff(&"work_4",2,1,Item.CUT_FISH)
		use_connected(&"plates",1)
		use_connected(&"nori",1)
		var cook_left:=maxf(0.0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer)
		kitchen.advance_work(cook_left+.01,{})
		kitchen.refresh_world()
		check(kitchen.state.slots[&"stove"].item==Item.POT_READY,"rice ready during fish prep")
		use_connected(&"stove",1)
		check(kitchen.state.held_item(1)==Item.FISH_ROLL,"shared canonical rice and fish assembly")
		handoff(&"work_4",1,2,Item.FISH_ROLL)
		use_connected(&"hatch",2)
		check(kitchen.state.served==1,"both cooks complete one actual sushi")
	print("CANAL ",checks," checks ",failures," failures")
	kitchen.free()
	quit(int(failures>0))
