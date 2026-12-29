extends "res://tests/seafood_flow_base.gd"

func _run() -> void:
	var order := preload("res://levels/world_order.gd")
	var progress := preload("res://game/campaign_progress.gd").new()
	check(order.IDS.size()==47 and order.IDS.slice(0,13)==[0,1,44,2,3,45,4,46,6,7,8,5,9], "approved order")
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	root.add_child(game)
	await process_frame
	game._show_map(true)
	await process_frame
	var route = game.page.route
	check(route.flags.size()==47 and route.labels.size()==47,"47 flags")
	for id in order.TUTORIAL_IDS:
		var location: Vector3 = route.stop(order.stop_for_id(id))
		check(route.vehicle.clear_at(location,15),"tutorial stop clear %d"%id)
		check(route.flags[order.stop_for_id(id)].get_node("OverviewCloth").mesh.size.x < route.flags[0].get_node("OverviewCloth").mesh.size.x,"small tutorial flag")
	route.overview=true
	for frame in 5:
		await process_frame
	for marker in route.flags:
		check(marker.rotation.is_zero_approx() and marker.get_node("OverviewCloth").visible and not marker.get_node("Detail").visible,"static distant cloth")
		check(marker.get_node("OverviewCloth").cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no tiny cloth shadow")
	for id in order.TUTORIAL_IDS:
		game._unload_kitchen()
		game._select_level(id)
		game._start_shift(true)
		kitchen=game.kitchen
		kitchen.set_physics_process(false)
		await process_frame
		check(kitchen.state.rules.duration==50 and kitchen.co_op and kitchen.state.rules.validation_error().is_empty(), "50 second duo lesson")
		check(kitchen.stations.size()>=8, "canonical stations resolve")
		if id==44:
			_check_walkable(1,[&"shrimp",&"prep",&"handoff"])
			_check_walkable(2,[&"plates",&"handoff",&"hatch",&"returns",&"sink",&"drain"])
			await _plates()
		elif id==45:
			_check_walkable(1,[&"pasta",&"stove",&"handoff",&"plates"])
			_check_walkable(2,[&"tomato",&"prep",&"pan",&"handoff",&"hatch"])
			await _pasta()
		else:
			_check_walkable(1,[&"potato",&"prep",&"divider3"])
			_check_walkable(2,[&"divider3",&"fryer",&"plates",&"hatch"])
			await _fry()
		print("TRAINING ",id+1," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," elapsed=",kitchen.state.elapsed," stars=",kitchen.state.stars())
		check(kitchen.state.elapsed < 50 and kitchen.state.served == 2 and kitchen.state.stars()>0,"two orders within lesson time")
	game.queue_free()
	await process_frame
	print("TRAINING: ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func _plates() -> void:
	for round in 2:
		_use(&"shrimp",0,1)
		_use(&"prep",kitchen.state.rules.chop_time,1)
		_use(&"prep",0,1)
		_use(&"handoff",0,1)
		_use(&"drain" if round else &"plates",0,2)
		_use(&"handoff",0,2)
		_use(&"hatch",0,2)
		if not round:
			_use(&"returns",0,2)
			_use(&"sink",kitchen.state.rules.wash_time,2)
			if kitchen.state.elapsed<12: kitchen.advance_work(12-kitchen.state.elapsed+.01,{})
	check(kitchen.state.served==2 and kitchen.state.plates_washed==1,"same plate reused")

func _pasta() -> void:
	for round in 2:
		if round and kitchen.state.elapsed<18: kitchen.advance_work(18-kitchen.state.elapsed+.01,{})
		_use(&"pasta",0,1)
		_use(&"stove",0,1)
		_use(&"tomato",0,2)
		_use(&"prep",kitchen.state.rules.chop_time,2)
		_use(&"prep",0,2)
		_use(&"pan",0,2)
		kitchen.advance_work(maxf(kitchen.state.rules.cook_time,kitchen.state.rules.boil_time-kitchen.state.rules.chop_time)+.1,{})
		_use(&"plates",0,1)
		_use(&"stove",0,1)
		_use(&"handoff",0,1)
		_use(&"handoff",0,2)
		_use(&"pan",0,2)
		_use(&"hatch",0,2)
	check(kitchen.state.served==2,"boil and fry combined meal")

func _fry() -> void:
	for round in 2:
		if round and kitchen.state.elapsed<18: kitchen.advance_work(18-kitchen.state.elapsed+.01,{})
		_use(&"potato",0,1)
		_use(&"prep",kitchen.state.rules.chop_time,1)
		_use(&"prep",0,1)
		# Throw from a clear cell on the prep side to the receiving side.
		kitchen.cooks[1].position=Vector3(-2.1,0,0)
		kitchen.cooks[2].position=Vector3(2.4,0,0)
		check(kitchen.flight.launch(1,Vector2.RIGHT),"launch chopped potato")
		kitchen.flight.advance(.6,{})
		var item:=kitchen.flight.nearby(2)
		if not item and not kitchen.flight.food.parcels.is_empty():
			var parcel=kitchen.flight.food.parcels.values()[0]
			kitchen.cooks[2].position=parcel.target
			item=kitchen.flight.nearby(2)
		if kitchen.state.slots[&"divider3"].item==Item.CUT_POTATO:
			# Aimed throw snaps to the shared counter. Retrieve from the other side.
			kitchen.cooks[2].position=Vector3(1.02,0,0)
			kitchen.cooks[2].face(Vector3.LEFT)
			check(kitchen.target_for(kitchen.cooks[2])==&"divider3" and kitchen.try_interact(2,&"divider3"),"receive thrown potato from shared counter")
		else:
			check(kitchen.state.held_item(2)==Item.CUT_POTATO or (item>0 and kitchen.flight.pick(2,item)),"receiving chef catches or picks thrown potato")
		_use(&"fryer",0,2)
		kitchen.advance_work(kitchen.state.rules.cook_time+.1,{})
		_use(&"plates",0,2)
		_use(&"fryer",0,2)
		_use(&"hatch",0,2)
	check(kitchen.state.served==2,"fried thrown potato served")


# Measure the actual station collision/reach geometry from each chef's spawn.
# The fryer room must permit receiving from both sides, not wandering across.
func _check_walkable(actor:int, ids:Array) -> void:
	var origin := kitchen.spawns[actor].position
	var start := Vector2i(roundi(origin.x/.295),roundi(origin.z/.295))
	var queue:Array[Vector2i]=[start]
	var seen:Dictionary={start:true}
	while not queue.is_empty():
		var cell:Vector2i=queue.pop_front()
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=cell+step
			if seen.has(n): continue
			var p:=Vector3(n.x*.295,0,n.y*.295)
			if absf(p.x)>kitchen.bounds.x-.32 or absf(p.z)>kitchen.bounds.y-.32 or not kitchen.flight._clear(p):continue
			seen[n]=true
			queue.append(n)
	for id in ids:
		var station:Kitchen.Station=kitchen.stations[id]
		var found:=false
		for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var at:Vector3=station.position+dir*(station.reach_size.x*.5+.43 if absf(dir.x)>0 else station.reach_size.y*.5+.43)
			if absf(at.x)>kitchen.bounds.x-.32 or absf(at.z)>kitchen.bounds.y-.32:continue
			var cell:=Vector2i(roundi(at.x/.295),roundi(at.z/.295))
			var neighbor_found:=false
			for d in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if seen.has(cell+d) and Vector3((cell.x+d.x)*.295,0,(cell.y+d.y)*.295).distance_to(at)<.32:
					neighbor_found=true
					break
			if not neighbor_found:continue
			var cook:=kitchen.cooks[actor]
			cook.position=at
			cook.face(-dir)
			if kitchen.target_for(cook)==id:
				found=true
				break
		check(found,"P%d accessible %s"%[actor,id])
	kitchen.cooks[actor].position=origin
