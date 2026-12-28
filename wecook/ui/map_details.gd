extends RefCounted

var meshes: Dictionary[StringName,Mesh] = {}
var instances := {}
var paint := ShaderMaterial.new()
var leaves := ShaderMaterial.new()


func _init() -> void:
	var shade := PlaneMesh.new()
	var tint := ShaderMaterial.new()
	tint.shader = preload("res://assets/shaders/map_contact.gdshader")
	shade.material = tint
	meshes[&"Contact"] = shade
	paint.shader = preload("res://assets/shaders/map_paint.gdshader")
	leaves.shader = paint.shader
	leaves.set_shader_parameter("sway", 0.07)
	# Keep only the extracted meshes owned by this map, not the whole
	# imported scene alive for the lifetime of the globally loaded script.
	var kit := load("res://assets/original/WC_MAP_DETAILS.glb") as PackedScene
	var source := kit.instantiate()
	for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		meshes[part.name] = part.mesh
	source.free()


func place(id: StringName, p: Vector3, yaw := 0.0, size := Vector3.ONE) -> void:
	if not instances.has(id):
		instances[id] = []
	instances[id].append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), p))


func flush(parent: Node3D) -> void:
	for id in instances:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[id]
		batch.instance_count = instances[id].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, instances[id][i])
		var node := MultiMeshInstance3D.new()
		node.name = id
		node.multimesh = batch
		if id == &"Contact":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var mat := batch.mesh.surface_get_material(0) as StandardMaterial3D
			if mat and mat.vertex_color_use_as_albedo:
				node.material_override = leaves if id in [&"Orchard", &"PetalTree"] else paint
		parent.add_child(node)
	instances.clear()


# Each bridge owns its batches, so the planks rise with the deck.
func deck(parent: Node3D) -> void:
	assert(instances.is_empty())
	for j in 19:
		place(&"Plank0" if j % 2 else &"Plank1", Vector3((j - 9) * 0.4, -0.04, 0))
	flush(parent)


func coast(terrain) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3289
	for key in terrain.heights:
		var tier: int = terrain.heights[key]
		var p: Vector3 = terrain.center(key)
		if tier < 0 and rng.randf() < 0.16:
			place(
				&"Scree",
				p + Vector3.UP * tier * terrain.STEP,
				rng.randf() * TAU,
				Vector3.ONE * rng.randf_range(0.24, 0.64)
			)
		for direction in terrain.NEIGHBORS:
			var other: Vector2i = key + direction
			if terrain.heights.has(other) or rng.randf() > 0.23:
				continue
			var rock := p.lerp(terrain.center(other), 0.73)
			rock.y = terrain.WATER - 0.08
			place(&"Scree", rock, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.75, 1.48))


func contact(p: Vector3, width: float, depth: float) -> void:
	place(&"Contact", p + Vector3.UP * 0.018, 0, Vector3(width, 1, depth))
