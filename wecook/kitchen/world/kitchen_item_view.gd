extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const PEPPER := Color("#ff7762")
const MUSHROOM := Color("#c9a3fa")
const CERAMIC := Color("#e9ecf9")
var models: Dictionary[State.Item, PackedScene] = {}
var _displayed := State.Item.EMPTY


func show_item(item: State.Item) -> void:
	if item == _displayed:
		return
	_displayed = item
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item == State.Item.EMPTY:
		return

	var model: PackedScene = models.get(item)
	if model != null:
		add_child(model.instantiate())
		return

	if item == State.Item.PLATE or item in State.PLATED:
		_cylinder(Vector3(0, 0.04, 0), 0.28, 0.08, CERAMIC)
		if item == State.Item.PLATE:
			_cylinder(Vector3(0, 0.078, 0), 0.21, 0.016, CERAMIC.darkened(0.22))
			return

	if item == State.Item.PLATED_DUO:
		_sphere(Vector3(-0.11, 0.12, -0.02), Vector3(0.2, 0.12, 0.19), PEPPER)
		_sphere(Vector3(0.07, 0.12, -0.09), Vector3(0.16, 0.12, 0.14), MUSHROOM)
		_sphere(Vector3(0.11, 0.12, 0.08), Vector3(0.18, 0.10, 0.13), PEPPER.darkened(0.15))
		_sphere(Vector3(-0.06, 0.12, 0.10), Vector3(0.14, 0.11, 0.14), MUSHROOM.lightened(0.12))
		return

	var pepper_items := [
		State.Item.PEPPER, State.Item.CUT_PEPPER, State.Item.ROAST_PEPPER, State.Item.PLATED_PEPPER,
	]
	var color := PEPPER if item in pepper_items else MUSHROOM
	if item == State.Item.BURNT:
		color = Color("#3a3340")
	if item == State.Item.PEPPER:
		_sphere(Vector3(-0.08, 0.13, 0), Vector3(0.21, 0.25, 0.22), color)
		_sphere(Vector3(0.07, 0.13, 0), Vector3(0.23, 0.27, 0.22), color)
		_cylinder(Vector3(0, 0.27, 0), 0.028, 0.12, Color("#72e2b2"))
	elif item == State.Item.MUSHROOM:
		_cylinder(Vector3(0, 0.08, 0), 0.062, 0.15, CERAMIC)
		_sphere(Vector3(0, 0.17, 0), Vector3(0.30, 0.15, 0.26), color)
	else:
		_sphere(Vector3(-0.10, 0.11, 0.04), Vector3(0.17, 0.11, 0.13), color)
		_sphere(Vector3(0.07, 0.11, -0.07), Vector3(0.15, 0.10, 0.17), color.darkened(0.12))
		_sphere(Vector3(0.10, 0.11, 0.10), Vector3(0.10, 0.08, 0.12), color.lightened(0.10))


func _cylinder(at: Vector3, radius: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 16
	_add_mesh(shape, at, Vector3.ONE, color)


func _sphere(at: Vector3, dimensions: Vector3, color: Color) -> void:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1
	shape.radial_segments = 12
	shape.rings = 6
	_add_mesh(shape, at, dimensions, color)


func _add_mesh(shape: Mesh, at: Vector3, dimensions: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.63
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = material
	mesh.position = at
	mesh.scale = dimensions
	add_child(mesh)
