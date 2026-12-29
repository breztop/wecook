extends "res://tests/seafood_flow_base.gd"
const K := Kitchen

func reachable(room: K, start: Vector3) -> Dictionary:
	var origin := Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue: Array[Vector2i] = [origin]
	var found := {origin:true}
	var tested := {origin:true}
	var i := 0
	while i < queue.size():
		var here := queue[i]
		i += 1
		for delta in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = here+delta
			if tested.has(next):
				continue
			tested[next]=true
			var p := Vector3(next.x*.59,0,next.y*.59)
			if room.motion.support(p) and room.flight._clear(p):
				found[next]=true
				queue.append(next)
	return found

# Use the original movement/physics code over the narrow bridge seams.
func walk_segment(room: K, a: Vector3, b: Vector3, actor: int) -> bool:
	var cook := room.cooks[actor]
	cook.position = a
	cook.velocity = Vector3.ZERO
	await physics_frame
	var direction := (b-a).normalized()
	var axis := Vector2(direction.x,direction.z)
	for i in 300:
		if cook.position.distance_to(b) < .19:
			return true
		room.drive_actor(actor,axis,1.0/60.0)
		if room.fallen(actor):
			return false
	return false

func _run() -> void:
	root.size=Vector2i(1280,720)
	for n in [24,25,26]:
		var room: K = load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(room)
		room.start_shift(true)
		room.set_physics_process(false)
		await process_frame
		var seen := reachable(room,room.cooks[1].position)
		print("L",n," cells ",seen.size()," spawn ",room.cooks[1].position," / ",room.cooks[2].position)
		var water := Vector3(0,0,0) if n == 24 else Vector3(-4.13,0,2.6) if n == 25 else Vector3(-2.95,0,2.95)
		check(room.motion.support(water)==null, "L%d open water stays unsafe"%n)
		var p2 := room.cooks[2].position
		check(seen.has(Vector2i(roundi(p2.x/.59),roundi(p2.z/.59))),"L%d players connected"%n)
		room.set_view(0)
		room.set_zoom(3)
		for station in room.stations.values():
			if not station.visible: continue
			var at: Vector3 = station.position
			var target := Vector2i(roundi(at.x/.59), roundi(at.z/.59))
			var access := false
			for dx in range(-4,5):
				for dz in range(-4,5):
					var cell := target+Vector2i(dx,dz)
					if seen.has(cell) and station.horizontal_offset(Vector3(cell.x*.59,0,cell.y*.59)).length() <= room.REACH:
						access=true
			check(access, "L%d unreachable %s"%[n,station.station_id])
			check(root.get_visible_rect().grow(-12).has_point(room.camera.unproject_position(station.item_view.global_position)), "L%d overview clipped %s"%[n,station.station_id])
		for actor in [1,2]:
			room.set_view(actor)
			room.set_zoom(0)
			for cell in seen:
				if cell.x%6!=0 or cell.y%6!=0: continue
				room.cooks[actor].position=Vector3(cell.x*.59,0,cell.y*.59)
				room.camera.position=room._camera_target()
				check(root.get_visible_rect().grow(-20).has_point(room.camera.unproject_position(room.cooks[actor].global_position+Vector3.UP*.5)), "L%d P%d close camera clipped"%[n,actor])
		var routes: Array
		match n:
			24: routes = [[Vector3(-5.31,0,-2.36),Vector3(5.31,0,-2.36)]]
			25: routes = [[Vector3(-5.31,0,0),Vector3(-3,0,0)], [Vector3(2.95,0,.59),Vector3(5.9,0,.59)]]
			26: routes = [[Vector3(-3.9,0,-1.18),Vector3(-2,0,-1.18)], [Vector3(2,0,1.18),Vector3(4.72,0,1.18)]]
		for route in routes:
			for actor in [1,2]:
				room.cooks[3-actor].position = room.spawns[3-actor].position
				check(await walk_segment(room, route[0] + Vector3.UP*.025, route[1] + Vector3.UP*.025, actor), "L%d P%d real bridge %s"%[n,actor,route])
		# One representative delivery by two actors; do not repeat score runs.
		kitchen = room
		room.start_shift(true)
		room.set_physics_process(false)
		await physics_frame
		var source := &"catchfish" if n == 24 else &"catchlobster"
		_use(source,0.0,1)
		_use(&"rinse",0.0,1)
		_use(&"rinse",State.RINSE_TIME,1)
		_use(&"rinse",0.0,1)
		if n == 24:
			_use(&"prep",room.state.rules.chop_time,1)
			_use(&"prep",0.0,1)
			_use(&"bench1",0.0,1)
			_use(&"platestock",0.0,2)
			_use(&"bench1",0.0,2)
		else:
			var steam := &"steam1" if n == 25 else &"steam"
			_use(steam,0.0,1)
			room.advance_work(room.state.rules.steam_time+.01,{})
			room.refresh_world()
			_use(&"plates",0.0,2)
			_use(steam,0.0,2)
		_use(&"hatch",0.0,2)
		check(room.state.served == 1,"L%d two-cook delivery"%n)
		room.free()
	print("SEAFOOD LARGE ",checks," checks ",failures," failures")
	quit(int(failures>0))
