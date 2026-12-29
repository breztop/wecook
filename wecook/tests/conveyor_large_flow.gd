extends "res://tests/late_large_map_flow.gd"

var regions: Dictionary = {}

# Use only an approach sampled from that cook's connected region, including
# the narrow aisle behind the belt. This prevents teleporting across dividers.
func use_connected(id: StringName,actor:int,duration:=0.0)->void:
	var station = kitchen.stations[id]
	var cook = kitchen.cooks[actor]
	var cells: Array = regions[actor].keys()
	cells.sort_custom(func(a,b):return Vector2(a).distance_squared_to(Vector2(station.position.x,station.position.z)/.59)<Vector2(b).distance_squared_to(Vector2(station.position.x,station.position.z)/.59))
	for cell in cells:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if station.horizontal_offset(at).length()>kitchen.REACH:continue
		cook.position=at
		cook.face((station.position-at).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)!=id:continue
		if kitchen.state.can_use(actor,id) and kitchen.try_interact(actor,id):
			if duration>0:kitchen.advance_work(duration+.001,{actor:id})
			kitchen.refresh_world()
			check(true,"use %s by P%d"%[id,actor])
			return
	check(false,"connected use %s by P%d"%[id,actor])

func check_belts()->void:
	var motion=kitchen.motion
	var state=kitchen.state
	for track in motion.tracks:
		var ids=track
		for i in ids.size():
			check(state.slots[ids[i]].kind==State.Kind.COUNTER,"belt only uses normal counters")
			if i>0:
				check(absf(kitchen.stations[ids[i]].position.distance_to(kitchen.stations[ids[i-1]].position)-1.18)<.001,"adjacent conveyor links")
		var first=state.slots[ids[0]]
		first.item=Item.CUT_BEEF;first.timer=2.1;first.stack=0
		var step:=floorf(motion.clock/1.35+1)*1.35+.001
		motion.advance(kitchen.flight.food,step,kitchen.flight._clear,true)
		check(state.slots[ids[0]].item==Item.CUT_BEEF,"replica never moves belt items")
		motion.advance(kitchen.flight.food,step+1.35,kitchen.flight._clear)
		check(state.slots[ids[1]].item==Item.CUT_BEEF and is_equal_approx(state.slots[ids[1]].timer,2.1),"exactly one tile and preserved processing state")
		check(state.slots[ids[0]].item==Item.EMPTY,"no duplicate at source")
		# Fill the line and block the end; a tick cannot drop or overwrite food.
		for key in ids:state.slots[key].item=Item.EGG
		motion.advance(kitchen.flight.food,step+2.7,kitchen.flight._clear)
		for key in ids:check(state.slots[key].item==Item.EGG,"blocked conveyor preserves cargo")
		for key in ids:state.slots[key].reset()
	kitchen.start_shift(true)
	kitchen.set_physics_process(false)

func burger()->void:
	use_connected(&"beef",1)
	use_connected(&"bench_13",1)
	kitchen.advance_work(1.35*12+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"bench_21"].item==Item.BEEF,"beef traverses both U turns")
	use_connected(&"bench_21",2)
	use_connected(&"prep",2,kitchen.state.rules.chop_time)
	use_connected(&"prep",2)
	use_connected(&"pan",2)
	kitchen.advance_work(kitchen.state.rules.cook_time+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(&"pan",2)
	use_connected(&"bun",2)
	use_connected(&"work",2)
	use_connected(&"cheese",1)
	use_connected(&"prep_2",1,kitchen.state.rules.chop_time)
	use_connected(&"prep_2",1)
	use_connected(&"work",1)
	use_connected(&"work",2)
	check(kitchen.state.held_item(2)==Item.CHEESEBURGER_DISH,"real burger assembled from shared cooked parts")
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"two cooks deliver cheeseburger")

func _run()->void:
	root.size=Vector2i(1280,720)
	for n in [35]:
		kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
		await physics_frame
		regions={}
		for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.cooks[actor].position)
		var seen:Dictionary=regions[1].duplicate()
		seen.merge(regions[2])
		print("L",n," regions ",regions[1].size(),"/",regions[2].size()," union ",seen.size())
		kitchen.set_view(0);kitchen.set_zoom(3)
		for station in kitchen.stations.values():
			var accessible:=false
			for cell in seen:
				if station.horizontal_offset(Vector3(cell.x*.59,0,cell.y*.59)).length()<=kitchen.REACH:
					accessible=true;break
			check(accessible,"accessible "+station.station_id)
			check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
		check_belts()
		burger()
		kitchen.free()
	print("CONVEYOR LARGE ",checks," checks ",failures," failures")
	quit(int(failures>0))
