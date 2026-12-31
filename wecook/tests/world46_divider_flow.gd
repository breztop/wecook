extends "res://tests/red_wall_flow.gd"
## The published one-window divider and the independent five-window candidate
## have identical food rules, not identical geometry. Never walk across it.
func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_43/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	var north:=targets_for(1);var south:=targets_for(2)
	var common:Array=[]
	for id in north:
		if south.has(id):common.append(id)
	print("WORLD46_DIVIDER cells ",regions[1].size(),"/",regions[2].size()," targets ",north.size(),"/",south.size()," shared ",common)
	check(common.has(&"work"),"original center serving exchange usable on both sides")
	for cell in regions[1]:check(not regions[2].has(cell),"divider preserved")
	for id in kitchen.stations:
		check(north.has(id) or south.has(id),"real usable station "+id)
	check(north.has(&"hatch"),"original north hatch accessible")
	check(north.has(&"steam") and north.has(&"steam_2") and south.has(&"mixer") and not north.has(&"mixer") and not south.has(&"steam"),"both kitchens retain roles")
	# Real walk to the hatch from the open north aisle. Target resolution
	# requires facing the actual service window, not its old trapped side.
	kitchen.cooks[1].position=Vector3(0,.025,-3.54)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	var hatch_x:float=kitchen.stations[&"hatch"].position.x-1.18
	check(await walk_to(1,func():return Vector3(hatch_x,0,-3.54),3.0),"north hatch physically walkable")
	kitchen.cooks[1].face(Vector3.RIGHT)
	check(kitchen.target_for(kitchen.cooks[1])==&"hatch","physical arrival focuses hatch")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	fish()
	for i in 3:
		var stocks:=[&"beef",&"carrot",&"shrimp"]
		var cuts:=[Item.CUT_BEEF,Item.CUT_CARROT,Item.CUT_SHRIMP]
		var raw:=[Item.RAW_BEEF_DUMPLINGS,Item.RAW_CARROT_DUMPLINGS,Item.RAW_SHRIMP_DUMPLINGS]
		var hot:=[Item.HOT_BEEF_DUMPLINGS,Item.HOT_CARROT_DUMPLINGS,Item.HOT_SHRIMP_DUMPLINGS]
		var dishes:=[Item.BEEF_DUMPLINGS_DISH,Item.CARROT_DUMPLINGS_DISH,Item.SHRIMP_DUMPLINGS_DISH]
		kitchen.advance_work(maxf(0.0,23.0*(i+1)+.01-kitchen.state.elapsed),{})
		use_connected(&"flour",1);handoff(&"work",1,2,Item.FLOUR)
		use_connected(&"mixer",2)
		var actor:=1 if i==0 else 2
		chop(stocks[i],&"prep_2" if actor==1 else &"prep_3",actor)
		if actor==1:handoff(&"work",1,2,cuts[i])
		use_connected(&"mixer",2)
		kitchen.advance_work(kitchen.state.rules.mix_time+.01,{});kitchen.refresh_world()
		use_connected(&"mixer",2);handoff(&"work",2,1,raw[i])
		use_connected(&"steam_2",1);handoff(&"work",1,2,Item.BOWL);use_connected(&"mixer",2)
		kitchen.advance_work(kitchen.state.rules.steam_time+.01,{});kitchen.refresh_world()
		check(kitchen.state.slots[&"steam_2"].item==hot[i],"actual steamed filling")
		if i==0:use_connected(&"plates_2",1)
		else:
			use_connected(&"plates_3" if i==1 else &"plates_4",2)
			handoff(&"work",2,1,Item.PLATE)
		use_connected(&"steam_2",1)
		check(kitchen.state.held_item(1)==dishes[i],"actual plated dumpling")
		if i==1:
			handoff(&"work",1,2,dishes[i]);use_connected(&"hatch_2",2)
		else:use_connected(&"hatch",1)
		check(kitchen.state.served==i+2,"original ticket served")
	use_connected(&"returns",1)
	check(kitchen.state.dirty_hands.get(1,0)==4,"finite plates returned")
	handoff(&"work",1,2,Item.DIRTY_PLATES)
	check(kitchen.state.dirty_hands.get(2,0)==4,"stack crosses only at table")
	use_connected(&"sink",2);use_connected(&"sink",2,kitchen.state.rules.wash_time)
	use_connected(&"drain",2)
	check(kitchen.state.held_item(2)==Item.PLATE and kitchen.state.plates_washed==1,"plate genuinely washed")
	print("WORLD46_DIVIDER ",checks," checks ",failures," failures; served=",kitchen.state.served)
	kitchen.free();quit(int(failures>0))
