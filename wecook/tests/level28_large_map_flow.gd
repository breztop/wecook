extends SceneTree
const K := preload("res://kitchen/world/kitchen.gd")
const Sync := preload("res://network/kitchen_sync.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func _reachable(room: K, start: Vector3) -> Dictionary:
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

func _layout(room: K, stamp: float) -> void:
	room.state.elapsed = stamp
	room.motion.seek(stamp)
	room.refresh_world()
	var seen := _reachable(room,Vector3(0,0,-7.08))
	var active := 0
	for station in room.stations.values():
		if not station.visible:
			continue
		active += 1
		var at: Vector3 = station.position
		var point := Vector2i(roundi(at.x/.59),roundi(at.z/.59))
		var reachable := false
		for dx in range(-4,5):
			for dz in range(-4,5):
				var cell := point+Vector2i(dx,dz)
				if not seen.has(cell):
					continue
				if station.horizontal_offset(Vector3(cell.x*.59,0,cell.y*.59)).length() <= room.REACH:
					reachable=true
					break
			if reachable:break
		check(reachable,"phase %.1f unreachable %s" % [stamp,station.station_id])
	print("LAYOUT ",stamp," active ",active," connected cells ",seen.size())
	# The most distant legal working points must stay within the personal camera.
	var screen := root.get_visible_rect()
	room.set_view(0)
	room.set_zoom(3)
	for station in room.stations.values():
		if station.visible:
			var p := room.camera.unproject_position(station.item_view.global_position)
			check(screen.grow(-12).has_point(p),"phase %.1f overview clipped %s" % [stamp,station.station_id])
	var samples := [Vector3(-17.1,0,-7.08),Vector3(-17.1,0,7.08),Vector3(4.72,0,-7.08),Vector3(-4.72,0,7.08)] if stamp<178.0 else [Vector3(17.1,0,-7.08),Vector3(17.1,0,7.08),Vector3(4.72,0,-7.08),Vector3(-4.72,0,7.08)]
	for actor in [1,2]:
		room.set_view(actor)
		room.set_zoom(0)
		for sample in samples:
			room.cooks[actor].position=sample
			room.camera.position=room._camera_target()
			var p := room.camera.unproject_position(room.cooks[actor].global_position+Vector3.UP*.5)
			check(screen.grow(-20).has_point(p),"phase %.1f P%d close camera clipped %s at %s" % [stamp,actor,sample,p])

func _transition(room: K) -> void:
	room.start_shift(true)
	room.set_physics_process(false)
	var motion = room.motion
	var left := Vector3(-14.16,0,-7.08)
	var center := Vector3(0,0,7.08)
	room.cooks[1].position = left
	room.cooks[2].position = center
	room.state.hands[1] = K.State.Item.CUT_POTATO
	room.state.slots[&"docktransfer1"].item = K.State.Item.CUT_FISH
	room.state.elapsed = 174.9
	motion.seek(174.9)
	room.advance_work(.30,{})
	check(motion.warning_lights.visible,"warning visibly flashes before migration")
	room.advance_work(.2,{})
	check(not motion.warning_lights.visible,"warning has off interval")
	room.advance_work(3.6,{})
	check(motion.is_transitioning(),"four-second transition locks movement")
	check(motion.support(Vector3(14.16,0,-7.08))==null,"incoming deck not yet walkable")
	check(room.cooks[1].position.distance_to(left)<.1,"left player retained until transfer")
	room.advance_work(1.15,{})
	check(room.cooks[1].position.x>9.0,"left player safely transferred at menu change")
	check(room.cooks[2].position.distance_to(center)<.1,"central player stays in place")
	room.advance_work(2.0,{})
	check(not motion.is_transitioning(),"transition completed")
	check(motion.support(room.cooks[1].position)!=null,"transferred player on safe right deck")
	check(motion.support(left)==null,"sunken island cannot be walked on")
	check(room.state.held_item(1)==K.State.Item.CUT_POTATO,"held food preserved")
	check(room.state.slots[&"pooltransfer1"].item==K.State.Item.CUT_FISH and room.state.slots[&"docktransfer1"].item==K.State.Item.EMPTY,"shared handoff remains after migration")
	var guest: K = load("res://levels/level_28/kitchen.tscn").instantiate()
	root.add_child(guest)
	guest.start_shift(true)
	guest.set_physics_process(false)
	var host_sync := Sync.new(room)
	var guest_sync := Sync.new(guest)
	check(guest_sync.apply(host_sync.snapshot(1,1),1,0)==1,"snapshot accepted unchanged")
	check(guest.motion.support(left)==null and guest.motion.support(Vector3(14.16,0,-7.08))!=null,"replica applies same active deck phase")
	check(guest.state.slots[&"pooltransfer1"].item==room.state.slots[&"pooltransfer1"].item,"replica preserves migrated counter")
	guest.free()
	room.start_shift(true)
	check(motion.support(left)!=null and motion.support(Vector3(14.16,0,-7.08))==null,"restart restores original map")

func _camera_regressions() -> void:
	for n in [21,23,27]:
		var room: K = load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(room)
		room.start_shift(true)
		room.set_physics_process(false)
		for actor in [1,2]:
			var at := room.cooks[actor].global_position + Vector3.UP*.45
			room.set_view(actor)
			for zoom in [0.0,1.5,3.0]:
				room.set_zoom(zoom)
				var screen := root.get_visible_rect()
				check(screen.grow(-12).has_point(room.camera.unproject_position(at)),"L%d P%d zoom %.1f visible" % [n,actor,zoom])
		room.free()

func _run() -> void:
	root.size=Vector2i(1280,720)
	var room: K = load("res://levels/level_28/kitchen.tscn").instantiate()
	root.add_child(room)
	room.start_shift(true)
	room.set_physics_process(false)
	await process_frame
	_layout(room,0.0)
	_layout(room,183.0)
	_transition(room)
	room.free()
	_camera_regressions()
	print("LEVEL28_LARGE ",checks," checks ",failures," failures")
	quit(int(failures>0))
