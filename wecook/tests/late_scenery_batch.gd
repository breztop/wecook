extends SceneTree

var failures := 0
var face_cache: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _room(n: int, enabled: bool) -> Node3D:
	ProjectSettings.set_setting("wecook/performance/static_batching", "on" if enabled else "off")
	var room = load("res://levels/level_%02d/kitchen.tscn" % n).instantiate()
	root.add_child(room)
	# RoomMotion.seek controls physical support, visibility and scripted decoration.
	return room

func _inventory(node: Node) -> Dictionary:
	var geometry := {}
	var draws := 0
	var meshes := 0
	var primitives := 0
	var batches := 0
	for mesh in node.find_children("*", "GeometryInstance3D", true, false):
		if not mesh.is_visible_in_tree():
			continue
		var resource: Mesh
		var count := 1
		if mesh is MeshInstance3D:
			resource = mesh.mesh
		elif mesh is MultiMeshInstance3D:
			resource = mesh.multimesh.mesh
			count = mesh.multimesh.instance_count
			batches += 1
		else:
			continue
		if not resource:
			continue
		var surface_count := resource.get_surface_count()
		if not face_cache.has(resource):
			face_cache[resource] = resource.get_faces().size() / 3
		var faces: int = face_cache[resource]
		draws += surface_count
		meshes += count
		primitives += faces * count
		# Shadow and material classes must not change in the late scenery policy.
		for i in surface_count:
			var mat: Material = mesh.get_active_material(i) if mesh is MeshInstance3D else mesh.material_override
			if mat == null:
				mat = resource.surface_get_material(i)
			var key := str([resource.get_class(), faces, mesh.cast_shadow, mesh.layers, mat.get_class() if mat else "", mat.albedo_color if mat is StandardMaterial3D else Color()])
			geometry[key] = geometry.get(key, 0) + count
	return {"draws": draws, "meshes": meshes, "primitives": primitives, "batches": batches, "geometry": geometry}

func _collisions(room: Node3D) -> Dictionary:
	var info := {}
	for body in room.find_children("*", "CollisionObject3D", true, false):
		var key := str([body.get_class(), body.collision_layer, body.collision_mask, body.global_transform])
		info[key] = info.get(key, 0) + 1
	return info

func _sample(room: Node3D, n: int) -> Array:
	var samples := []
	for stamp in ([0.0, 179.0, 183.0] if n == 28 else [0.0]):
		room.motion.seek(stamp)
		var result := _inventory(room)
		result.collisions = _collisions(room)
		samples.append(result)
	return samples

func _run() -> void:
	for n in [28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42]:
		var before_room := _room(n, false)
		var before := _sample(before_room, n)
		before_room.free()
		face_cache.clear()
		var after_room := _room(n, true)
		var after := _sample(after_room, n)
		for i in before.size():
			var a: Dictionary = before[i]
			var b: Dictionary = after[i]
			_check(a.geometry == b.geometry, "L%d phase %d mesh/material/shadow inventory changed" % [n,i])
			_check(a.collisions == b.collisions, "L%d phase %d body collision changed" % [n,i])
			_check(a.meshes == b.meshes and a.primitives == b.primitives, "L%d phase %d geometry changed" % [n,i])
			_check(b.draws <= a.draws, "L%d draw estimate regressed" % n)
			print("L", n, " phase ", i, " surfaces ", a.draws, " -> ", b.draws, " tris ", a.primitives, " batches ", b.batches)
		after_room.free()
		face_cache.clear()
		await process_frame
	print("LATE_SCENERY_BATCH failures=", failures)
	quit(int(failures > 0))
