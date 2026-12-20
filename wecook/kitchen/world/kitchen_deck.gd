extends Node3D

const TILE := preload("res://assets/modules/floors/T_TILE_A.glb")
const PLATFORM := preload("res://assets/modules/floors/T_PLATFORM_2X2.glb")
const RAIL := preload("res://assets/modules/walls/W_WALL_LOW.glb")

@export var market := false
@export var backdrop_left: PackedScene
@export var backdrop_right: PackedScene
@export var backdrop_scale := Vector2.ONE
@export var floor_colors: Array[Color] = []


func _ready() -> void:
	_waterfront()
	var tiles: Array[Transform3D] = []
	var foundation: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	for row in 6:
		for col in 10:
			var center := Vector3((col - 4.5) * 1.44, 0, (row - 2.5) * 1.37)
			tiles.append(Transform3D(Basis.from_scale(Vector3(2.43, 1.6, 2.31)), center))
			if col % 2 == 0 and row % 2 == 0:
				foundation.append(Transform3D(Basis.from_scale(Vector3(2.45, 2.0, 2.34)),
						center + Vector3(0.72, -0.69, 0.685)))
	for side in [-1, 1]:
		for row in 6:
			rails.append(Transform3D(Basis.from_scale(Vector3(0.64, 1.45, 2.33)),
					Vector3(side * 7.34, 0, (row - 2.5) * 1.37)))
		for col in 10:
			rails.append(Transform3D(Basis.from_scale(Vector3(2.4, 0.85 if side > 0 else 1.65, 0.66)),
					Vector3((col - 4.5) * 1.44, 0, side * 4.25)))
	var colors := [Color("#a06d53"), Color("#bd9263")] if market else [Color("#507583"), Color("#658c96")]
	_batch(TILE, tiles, colors if floor_colors.is_empty() else floor_colors)
	_batch(PLATFORM, foundation)
	_batch(RAIL, rails)
	if backdrop_left and backdrop_right:
		_prop(backdrop_left, Vector3(-5.8, -0.7, -5.7), backdrop_scale.x)
		_prop(backdrop_right, Vector3(5.2, -0.7, -5.7), backdrop_scale.y)
	elif market:
		_prop(preload("res://assets/map/LS_CS_SHOP_A.glb"), Vector3(-5.8, -0.7, -5.7), 1.05)
		_prop(preload("res://assets/map/LS_CS_RAMEN_STALL.glb"), Vector3(4.6, -0.55, -5.4), 1.1)
	else:
		_prop(preload("res://assets/map/LS_SP_ROCKET.glb"), Vector3(-6, -1.32, -5.6), 1.02)
		_prop(preload("res://assets/map/LS_SP_DOME.glb"), Vector3(4.9, -1.2, -5.7), 1.24)
	if market:
		_prop(preload("res://assets/map/LS_CS_LANTERN_STRING.glb"), Vector3(0, -0.65, -4.9), 1.0)
		for side in [-1, 1]:
			_prop(preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb"), Vector3(side * 8.3, -0.67, -3.7), 1.55)
	else:
		_prop(preload("res://assets/map/LS_SP_ANTENNA.glb"), Vector3(1.8, -0.84, -5.1), 1.05)
		for side in [-1, 1]:
			_prop(preload("res://assets/map/LS_SP_CRYSTAL.glb"), Vector3(side * 8.18, -1.03, -3.1), 1.2)


func _waterfront() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 26)
	water.mesh = plane
	water.position.y = -0.84
	var waves := ShaderMaterial.new()
	waves.shader = preload("res://assets/shaders/sea.gdshader")
	water.material_override = waves
	add_child(water)
	for side: int in [-1, 1]:
		var x := side * 8.27
		for z in [-2.35, 0.54, 3.38]:
			_prop(preload("res://assets/map/LS_PIER.glb"), Vector3(x, -1.14, z), 0.91, PI / 2)
		_prop(preload("res://assets/map/LS_PROP_BARREL.glb"), Vector3(x, -0.27, 3.48), 1.28)
		_prop(preload("res://assets/map/LS_PROP_CRATE.glb"), Vector3(x, -0.27, 2.6), 1.04, 0.23)
		_prop(preload("res://assets/map/LS_PROP_LAMP.glb"), Vector3(x, -0.27, 1.71), 0.82)
		if market:
			_prop(preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb"), Vector3(x, -0.29, -0.04), 1.13)
			_prop(preload("res://assets/map/LS_CS_SUSHI_CART.glb"), Vector3(side * 2.15, -0.48, -5.39), 1.06)
		else:
			_prop(preload("res://assets/map/LS_SP_ROVER.glb"), Vector3(x, -0.27, -0.25), 0.84, side * 0.48)
			_prop(preload("res://assets/map/LS_SP_CRYSTAL.glb"), Vector3(side * 3.64, -0.71, -5.58), 0.82)
	for i in range(-2, 3):
		_prop(preload("res://assets/map/LS_PIER.glb"), Vector3(i * 3.2, -1.45, -5.28), 1.0)


func _prop(scene: PackedScene, at: Vector3, factor: float, yaw := 0.0) -> void:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = at
	model.rotation.y = yaw
	model.scale = Vector3.ONE * factor


# The kit's static modules each have a single mesh child. Batch the repeats
# without touching the independent floor and wall collision shapes.
func _batch(scene: PackedScene, transforms: Array[Transform3D], colors: Array = []) -> void:
	var source := scene.instantiate()
	var part := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = part.mesh
	batch.use_colors = not colors.is_empty()
	batch.instance_count = transforms.size()
	var visual := MultiMeshInstance3D.new()
	if batch.use_colors:
		var ceramic := StandardMaterial3D.new()
		ceramic.vertex_color_use_as_albedo = true
		ceramic.roughness = 0.75
		visual.material_override = ceramic
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index] * part.transform)
		if batch.use_colors:
			batch.set_instance_color(index, colors[(index + floori(index / 10.0)) % 2])
	visual.multimesh = batch
	add_child(visual)
	source.free()
