extends Node3D

# Units here are metres. All helpers use local coordinates so the same
# fixtures can ride a platform or stay attached to the scenery.
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
var materials := {}
var cube := BoxMesh.new()


func paint(color: String, glow := false) -> StandardMaterial3D:
	var key := color + str(glow)
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.74
		if glow:
			mat.emission_enabled = true
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 1.6
		materials[key] = mat
	return materials[key]


func shape(mesh: Mesh, at: Vector3, color: String, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint(color, glow)
	node.position = at
	add_child(node)
	return node


func box(at: Vector3, size: Vector3, color: String, glow := false) -> MeshInstance3D:
	var node := shape(cube, at, color, glow)
	node.scale = size
	return node


func beam(a: Vector3, b: Vector3, width: float, color: String) -> MeshInstance3D:
	var node := box((a+b)*0.5, Vector3(width,width,a.distance_to(b)), color)
	node.look_at(to_global(b), Vector3.RIGHT if a.x == b.x and a.z == b.z else Vector3.UP)
	return node


func ring(at: Vector3, radius: float, width: float, color: String, glow := false) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - width
	torus.outer_radius = radius + width
	torus.rings = 36
	torus.ring_segments = 6
	return shape(torus, at, color, glow)


func orb(at: Vector3, size: Vector3, color: String, glow := false) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	var node := shape(ball,at,color,glow)
	node.scale = size
	return node


func lamp(at: Vector3, color: String, radius := 3.6) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(color)
	light.omni_range = radius
	light.light_energy = 1.6
	add_child(light)
	return light


func prop(scene: PackedScene, at: Vector3, span: float, yaw := 0.0) -> Node3D:
	var node: Node3D = scene.instantiate()
	add_child(node)
	var bounds := ItemView.model_bounds(node)
	node.scale *= span / bounds.size[bounds.size.max_axis_index()]
	node.rotation.y = yaw
	node.position = at - node.basis * bounds.get_center()
	return node
