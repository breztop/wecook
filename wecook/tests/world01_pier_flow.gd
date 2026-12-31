extends "res://tests/red_wall_flow.gd"
## A first-shift route, measured on the same physical kitchen used by arena 1.
const BOARD_IDS := [&"prep", &"prep_2", &"prep_3", &"prep_4"]
var approaches: Dictionary = {}

# This fixed pier has no RoomMotion. Query the actual static collision
# shape using the same radius/height as the authored chef capsule.
func reachable(room: Kitchen, start: Vector3) -> Dictionary:
	var origin := Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue: Array[Vector2i] = [origin]
	var found := {origin:true}
	var tested := {origin:true}
	var q := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .29
	capsule.height = 1.13
	q.shape = capsule
	q.collision_mask = 1
	var i := 0
	while i < queue.size():
		var here := queue[i]
		i += 1
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = here+dir
			if tested.has(next): continue
			tested[next] = true
			var at := Vector3(next.x*.59,.59,next.y*.59)
			if absf(at.x) > room.bounds.x-.30 or absf(at.z) > room.bounds.y-.30: continue
			q.transform = Transform3D(Basis.IDENTITY,at)
			if not room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): continue
			found[next] = true
			queue.append(next)
	return found

func collect_approaches(actor: int) -> void:
	approaches.clear()
	var chef = kitchen.cooks[actor]
	var old: Vector3 = chef.position
	for station in kitchen.stations.values():
		var cells: Array[Vector2i] = []
		for cell: Vector2i in regions[actor]:
			var at := Vector3(cell.x*.59,.025,cell.y*.59)
			if station.horizontal_offset(at).length() > kitchen.REACH: continue
			chef.position = at
			chef.face((station.position-at).slide(Vector3.UP).normalized())
			if kitchen.target_for(chef) == station.station_id: cells.append(cell)
		approaches[station.station_id] = cells
	chef.position = old

func distances(from: Dictionary, region: Dictionary) -> Dictionary:
	var out := from.duplicate()
	var queue: Array = out.keys()
	var k := 0
	while k < queue.size():
		var here: Vector2i = queue[k]
		k += 1
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = here + dir
			if not region.has(next): continue
			var d: int = out[here]+1
			if not out.has(next) or d < out[next]:
				out[next] = d
				queue.append(next)
	return out

func route_steps(source: StringName) -> int:
	var first := {}
	for cell in approaches[source]: first[cell] = 0
	var current := distances(first,regions[1])
	var boards := {}
	for id in BOARD_IDS:
		for cell in approaches[id]:
			if current.has(cell): boards[cell] = current[cell]
	current = distances(boards,regions[1])
	var plates := {}
	for cell in approaches[&"plates"]:
		if current.has(cell): plates[cell] = current[cell]
	current = distances(plates,regions[1])
	var best := 100000
	for cell in approaches[&"hatch"]:
		if current.has(cell): best = mini(best,current[cell])
	return best

func _run() -> void:
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path=""
	game.audio.silent=true
	game.lan.match_log.enabled=false
	root.add_child(game)
	game.set_process(false)
	game._select_level(0)
	game._start_shift(true)
	TranslationServer.set_locale("en")
	kitchen=game.kitchen
	kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var goals:=targets_for(actor)
		print("WORLD1 P",actor," safe ",regions[actor].size()," targets ",goals.size(),"/",kitchen.stations.size())
		for id in kitchen.stations:
			check(goals.has(id),"P%d reaches %s"%[actor,id])
	collect_approaches(1)
	print("WORLD1 route steps fish=",route_steps(&"fish")," shrimp=",route_steps(&"shrimp")," step_m=.59")
	if "--measure" in OS.get_cmdline_user_args():
		game.free()
		quit(int(failures>0))
		return
	check(route_steps(&"fish")<=24,"fish path retains measurable improvement")
	check(route_steps(&"shrimp")<=12,"shrimp path did not regress")
	kitchen.start_shift(true); kitchen.set_physics_process(false)
	await physics_frame
	check(await walk_to(1,func():return Vector3(2.36,0,1.77),3.0),"P1 physically crosses south prep aisle")
	check(await walk_to(2,func():return Vector3(4.72,0,-2.36),2.0),"P2 approaches north aisle")
	check(await walk_to(2,func():return Vector3(-3.54,0,-2.36),4.0),"P2 physically crosses north prep aisle")
	check(not kitchen.fallen(1) and not kitchen.fallen(2),"both lanes supported")
	kitchen.start_shift(true); kitchen.set_physics_process(false)
	await physics_frame
	for n in ["WorkDecor","Work12Decor","Work17Decor","Work20Decor","CleanerCartDecor"]:
		var prop := kitchen.get_node("World/Stations/"+n)
		check(prop is StaticBody3D and prop.is_in_group("food_blocker") and not prop is Kitchen.Station,"decor is collision only, never a work station")
	# Shared real recipe and handoff: P1 cuts fish, P2 plates and serves.
	var presenter:=preload("res://ui/kitchen_presenter.gd").new()
	var panel:=game.hud.get_node("Layout/LessonCoach")
	game._refresh_hud()
	check(panel.visible and panel.get_node("Text").text=="Slice fish first","first lesson uses actual visible shared duo panel")
	check(presenter.hud_view(kitchen.state,{},false,true,1).coach=="Slice fish first","first ticket names fish rather than either raw food")
	use_connected(&"fish",1)
	check(presenter.hud_view(kitchen.state,{},false,true,1).coach=="Put the ingredient on the prep board and keep holding Use.","raw fish has next actual prep instruction")
	use_connected(&"prep",1,kitchen.state.rules.chop_time)
	check(presenter.hud_view(kitchen.state,{},false,true,1).coach=="Take sliced fish","finished cut board has pickup instruction")
	use_connected(&"prep",1)
	check(presenter.hud_view(kitchen.state,{},false,true,1).coach=="Plate sliced fish","sliced fish has next actual plate instruction")
	game._refresh_hud()
	check(panel.visible and panel.get_node("Text").text=="Plate sliced fish","actual panel advances with completed cut fish")
	handoff(&"work_21",1,2,Item.CUT_FISH)
	use_connected(&"plates",2)
	check(kitchen.state.held_item(2)==Item.FISH_PLATE,"fish on real plate")
	check(presenter.hud_view(kitchen.state,{},false,true,2).coach=="Your dish matches a ticket. Take it to the courier hatch.","plated fish has actual serve instruction")
	use_connected(&"work_24",2)
	check(presenter.hud_view(kitchen.state,{},false,true,1).coach=="Take staged Fish sashimi","staged matching plate does not ask teammate to chop another")
	use_connected(&"work_24",2)
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"first fish served")
	check(presenter.hud_view(kitchen.state,{},false,true,2).coach=="Slice shrimp first","actual order refill immediately gives the next ingredient")
	game._refresh_hud()
	check(panel.visible and panel.get_node("Text").text=="Slice shrimp first","actual shared panel follows next ticket")
	kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
	check(presenter.hud_view(kitchen.state,{},false,true,2).coach=="Slice shrimp first","next real shrimp ticket changes the shared HUD")
	chop(&"shrimp",&"prep_3",2)
	check(presenter.hud_view(kitchen.state,{},false,true,2).coach=="Plate sliced shrimp","sliced shrimp has actual plating instruction")
	use_connected(&"plates",2)
	check(kitchen.state.held_item(2)==Item.SHRIMP_PLATE,"shrimp on real plate")
	use_connected(&"hatch",2)
	check(kitchen.state.served==2,"second shrimp served")
	check(kitchen.state.clean_plates==2,"auto plates remain introductory")
	print("WORLD1 PIER ",checks," checks ",failures," failures")
	game.free(); quit(int(failures>0))
