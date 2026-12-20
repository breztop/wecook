extends Node3D

# Shared tabletop lighting and props. All dimensions are in scene units.
const SEA := preload("res://assets/shaders/sea.gdshader")

var camera: Camera3D
var sun: DirectionalLight3D
var rim: DirectionalLight3D
var paints := {}


func light_stage(height: float, pitch: float, target: Vector3) -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = height
	camera.position = target + Vector3(0, sin(pitch), cos(pitch)) * 23
	camera.rotation.x = -pitch
	camera.current = true
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#83dcfa")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#ffe9ec")
	sky.ambient_light_energy = 0.27
	camera.environment = sky
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.91, -0.6, 0)
	sun.light_color = Color("#fff4dd")
	sun.light_energy = 0.31
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.72
	sun.shadow_blur = 1.65
	sun.directional_shadow_max_distance = 42
	add_child(sun)
	rim = DirectionalLight3D.new()
	rim.rotation = Vector3(-0.33, 2.5, 0)
	rim.light_color = Color("#ffefbd")
	rim.light_energy = 0.25
	add_child(rim)


func sea(y: float, span: float) -> MeshInstance3D:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(span, span)
	water.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = SEA
	water.material_override = material
	water.position.y = y
	add_child(water)
	return water


func prop(scene: PackedScene, at: Vector3, factor: float, yaw := 0.0) -> Node3D:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	return model


func piece(shape: PrimitiveMesh, at: Vector3, dimensions: Vector3, tone: String) -> MeshInstance3D:
	if not paints.has(tone):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		mat.roughness = 0.68
		paints[tone] = mat
	shape.material = paints[tone]
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position = at
	part.scale = dimensions
	add_child(part)
	return part


func block(at: Vector3, dimensions: Vector3, tone: String) -> MeshInstance3D:
	return piece(BoxMesh.new(), at, dimensions, tone)


func oval(at: Vector3, dimensions: Vector3, tone: String) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radial_segments = 20
	ball.rings = 10
	return piece(ball, at, dimensions, tone)


func drum(at: Vector3, dimensions: Vector3, tone: String) -> MeshInstance3D:
	var disk := CylinderMesh.new()
	disk.height = 1
	disk.radial_segments = 48
	return piece(disk, at, dimensions, tone)
