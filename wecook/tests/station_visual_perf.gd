extends SceneTree

# Run against the actual station scenes, not a substitute UI implementation.
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _visual(station) -> Array:
	return [station.selection.visible, station.title.visible, station.title.modulate,
		station.status.visible, station.status.text, station.status.modulate, station.meter.visible,
		station.meter.scale, station.item_view._displayed, station.item_view._count]


func _measure(room: Kitchen, full: bool) -> int:
	var start := Time.get_ticks_usec()
	for repeat in 240:
		for station in room.stations.values():
			if full:
				# Force the previous complete work path even on an idle station.
				station._cached_visual_kind = -1
			station.render_slot(room.state, 0)
	return Time.get_ticks_usec() - start


func _run() -> void:
	# Preserve independent per-device material/animation state while sharing
	# the buffers. Different shapes and dimensions must not alias.
	var trim = preload("res://kitchen/world/station_trim.gd").new()
	root.add_child(trim)
	var first = trim._box(Vector3.ZERO, Vector3(1.0, 0.2, 0.5), "ffffff")
	var other = trim._box(Vector3.ONE, Vector3(1.0, 0.2, 0.5), "ff0000")
	var larger = trim._box(Vector3.ONE, Vector3(2.0, 0.2, 0.5), "ffffff")
	_check(first.mesh == other.mesh and first.mesh != larger.mesh, "same geometry only")
	_check(first.material_override != other.material_override, "material remains per instance")
	trim.free()
	for level in ["08", "21", "28", "41"]:
		var room := load("res://levels/level_%s/kitchen.tscn" % level).instantiate() as Kitchen
		root.add_child(room)
		room.set_physics_process(false)
		room.start_shift(true)
		room.set_process(false)
		var cached := 0
		var match_plan := room._food_plan(false)
		var preview_plan := room._food_plan(true)
		_check(preview_plan.size() <= match_plan.size(), "preview plan is limited")
		if level == "41":
			_check(preview_plan.size() < match_plan.size(), "bakery intermediate warm-up is not synchronous")
			print("bakery food resource IDs: initial=", preview_plan.size(), "/", match_plan.size())
		for key in room.stations:
			var station = room.stations[key]
			station.render_slot(room.state, 0)
			var before := _visual(station)
			station.render_slot(room.state, 0)
			_check(before == _visual(station), "unchanged render " + str(key))
			cached += int(station._cached_visual_kind >= 0)
			for focus in [1, 2, 3, 0]:
				station.render_slot(room.state, focus)
				before = _visual(station)
				station._cached_visual_kind = -1
				station.render_slot(room.state, focus)
				_check(before == _visual(station), "focus update " + str(key))
			if station.kind == State.Kind.COUNTER:
				var slot: State.Slot = room.state.slots[key]
				var old := slot.item
				slot.item = State.Item.PLATE
				station.render_slot(room.state, 0)
				_check(station.item_view._displayed == State.Item.PLATE, "plate appears " + str(key))
				slot.item = old
				station.render_slot(room.state, 0)
				_check(station.item_view._displayed == old, "counter restores " + str(key))
		var meshes := {}
		var trim_instances := 0
		for station in room.stations.values():
			for node in station.trim.get_children():
				if node is MeshInstance3D and node.mesh is PrimitiveMesh:
					meshes[node.mesh.get_rid()] = true
					trim_instances += 1
		_check(trim_instances > meshes.size(), "identical trim primitive geometry reused")
		print("trim primitive instances=", trim_instances, ", unique mesh RIDs=", meshes.size())
		var complete := _measure(room, true)
		var idle := _measure(room, false)
		print("level ", level, ": idle candidates ", cached, "/", room.stations.size(),
			", forced full-path us=", complete, ", cached us=", idle)
		var fx := room.effects
		fx.reset()
		_check(not fx.is_processing(), "no empty effects frame callback")
		fx._burst(Vector3.ZERO, Color.WHITE, 6, 0.1, 1.0)
		_check(fx.is_processing() and fx.particles.size() == 6, "active burst callback")
		var identities := {}
		for puff in fx.particles:
			identities[puff.get_instance_id()] = true
		fx._process(10.0)
		_check(fx.particles.is_empty() and not fx.is_processing(), "expired empty effect callback")
		fx._burst(Vector3.ZERO, Color.WHITE, 6, 0.1, 1.0)
		for puff in fx.particles:
			_check(identities.has(puff.get_instance_id()) and puff.age == 0.0, "recycle expired particle")
		fx.reset()
		_check(fx._spare_puffs.size() == 6 and not fx.is_processing(), "recycle live particle on reset")
		room.free()
		await process_frame
		await process_frame
	print("station visual regression: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
	quit(int(failures != 0))
