extends "res://tests/conveyor_large_flow.gd"

const OUTPUTS := [&"bench_17",&"bench_23",&"bench_26"]

func next_tick(replica:=false)->void:
	var motion=kitchen.motion
	motion.advance(kitchen.flight.food,(floorf(motion.clock/1.35)+1.0)*1.35+.001,kitchen.flight._clear,replica)

func transfer(stock:StringName,entry:StringName,actor:int,receiver:int,item:Item)->void:
	use_connected(stock,actor)
	use_connected(entry,actor)
	var current:=entry
	for i in 18:
		if current in OUTPUTS:break
		kitchen.advance_work((floorf(kitchen.motion.clock/1.35)+1.0)*1.35+.001-kitchen.motion.clock,{})
		var found:StringName=&""
		for key in kitchen.motion.belt_out[current]:
			if kitchen.state.slots[key].item==item:found=key;break
		check(not found.is_empty(),"one conveyor step from "+current)
		if found.is_empty():return
		check(kitchen.state.slots[current].item==Item.EMPTY,"source cleared")
		current=found
	check(current in OUTPUTS,"ingredient reaches a pickup branch")
	kitchen.refresh_world()
	use_connected(current,receiver)
	check(kitchen.state.held_item(receiver)==item,"other cook retrieves transferred ingredient")

func branch_checks()->void:
	var s=kitchen.state
	var m=kitchen.motion
	# All tracks are adjacent, and only canonical normal counters carry cargo.
	for track in m.tracks:
		for i in track.size():
			check(s.slots[track[i]].kind==State.Kind.COUNTER,"belt counter")
			if i>0:check(absf(kitchen.stations[track[i]].position.distance_to(kitchen.stations[track[i-1]].position)-1.18)<.001,"adjacent links")
	# Test the former multi-track bug right at an input/merge.
	s.slots[&"bench_4"].item=Item.FLOUR
	s.slots[&"bench_4"].timer=3.25
	next_tick(true)
	check(s.slots[&"bench_4"].item==Item.FLOUR,"replica does not process belt")
	next_tick()
	check(s.slots[&"bench_11"].item==Item.FLOUR and s.slots[&"bench_16"].item==Item.EMPTY,"one step at center merge")
	check(is_equal_approx(s.slots[&"bench_11"].timer,3.25),"processing metadata retained")
	next_tick()
	check(s.slots[&"bench_16"].item==Item.FLOUR and s.slots[&"bench_20"].item==Item.EMPTY,"one step onward")
	# Full graph: no disappearances even at shared branch and merge.
	for track in m.tracks:
		for key in track:s.slots[key].item=Item.EGG
	next_tick()
	for track in m.tracks:
		for key in track:check(s.slots[key].item==Item.EGG,"blocked network retains item")
	for track in m.tracks:
		for key in track:s.slots[key].reset()
	# Across three consecutive isolated ticks each outgoing direction is used.
	var branches:Dictionary={}
	for i in 3:
		s.slots[&"bench_20"].item=Item.BEEF
		next_tick()
		for key in m.belt_out[&"bench_20"]:
			if s.slots[key].item==Item.BEEF:
				branches[key]=true;s.slots[key].reset()
		check(s.slots[&"bench_20"].item==Item.EMPTY,"split moves one item")
	check(branches.size()==3,"all three output choices used")
	kitchen.start_shift(true);kitchen.set_physics_process(false)

func dual_meals()->void:
	transfer(&"fish",&"bench_3",1,2,Item.FISH)
	use_connected(&"prep",2,kitchen.state.rules.chop_time)
	use_connected(&"prep",2)
	use_connected(&"steam",2)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(&"steam",2)
	check(kitchen.state.held_item(2)==Item.STEAMED_FISH_DISH,"fish steamed and plated")
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"actual fish delivered")
	kitchen.advance_work(maxf(0,23.01-kitchen.state.elapsed),{})
	transfer(&"flour",&"bench_2",1,2,Item.FLOUR)
	use_connected(&"mixer",2)
	transfer(&"beef",&"bench_4",1,2,Item.BEEF)
	use_connected(&"prep_2",2,kitchen.state.rules.chop_time)
	use_connected(&"prep_2",2)
	use_connected(&"mixer",2)
	kitchen.advance_work(kitchen.state.rules.mix_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"mixer",2)
	check(kitchen.state.held_item(2)==Item.RAW_BEEF_DUMPLINGS,"shared beef dumplings recipe")
	use_connected(&"steam_2",2)
	use_connected(&"mixer",2)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(&"steam_2",2)
	check(kitchen.state.held_item(2)==Item.BEEF_DUMPLINGS_DISH,"beef dumplings plated")
	use_connected(&"hatch_2",2)
	check(kitchen.state.served==2,"two real cooperative meals")

func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_44/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	var targets:Dictionary={}
	for cell in regions[1]:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		for station in kitchen.stations.values():
			if station.horizontal_offset(at).length()>kitchen.REACH:continue
			kitchen.cooks[1].position=at
			kitchen.cooks[1].face((station.position-at).slide(Vector3.UP).normalized())
			if kitchen.target_for(kitchen.cooks[1])==station.station_id:targets[station.station_id]=true
	kitchen.set_view(0);kitchen.set_zoom(3)
	for station in kitchen.stations.values():
		if station.station_id not in [&"bench_11",&"bench_20"]:
			check(targets.has(station.station_id),"usable target "+station.station_id)
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
	check(regions[1]==regions[2],"both players can reach all service lanes")
	check(kitchen.motion.belt_out[&"bench_20"].size()==3,"automatic three-way junction")
	# Actual motions across the widened rear operating aisle.
	kitchen.cooks[1].position=Vector3(-5.9,.025,-4.72)
	check(await walk_to(1,func():return Vector3(5.9,0,-4.72),3.5),"walk along rear stock-loading aisle")
	branch_checks()
	dual_meals()
	kitchen.free()
	print("WORLD47_BRANCH ",checks," checks ",failures," failures")
	quit(int(failures>0))
