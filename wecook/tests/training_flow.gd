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
		check(kitchen.stations.size()>=8, "inherited common stations resolve")
		if id==44: await _plates()
		elif id==45: await _pasta()
		else: await _fry()
		print("TRAINING ",id+1," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," elapsed=",kitchen.state.elapsed," stars=",kitchen.state.stars())
		check(kitchen.state.stars()>0,"tutorial success")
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
	check(kitchen.state.served==1,"boil and fry combined meal")

func _fry() -> void:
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
	check(kitchen.state.served==1,"fried thrown potato served")
