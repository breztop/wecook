extends Node3D

# A pointy-topped island with the two service stops on its central road.
const RADIUS := 0.64
const STEP := RADIUS * 1.7320508
const STOPS := [-2.0 * STEP, 2.0 * STEP]
const COLORS := ["#7389a7", "#819cb4", "#84bc8e", "#90cb97", "#dbbc85", "#39748b"]
const WHEEL := preload("res://assets/map/LS_VAN_WHEEL.glb")

var camera := Camera3D.new()
var van: Node3D
var wheels: Array[Node3D] = []
var markers: Array[Node3D] = []
var selected := -1
var trip: Tween


func _ready() -> void:
	# The left 400 canvas pixels belong to the home panel.
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.25
	camera.position = Vector3(-3.125, 15 * sin(0.85), 15 * cos(0.85))
	camera.rotation.x = -0.85
	camera.current = true
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#12334b")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#e1ecff")
	sky.ambient_light_energy = 0.29
	camera.environment = sky
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation = Vector3(-0.99, -0.55, 0)
	sunlight.light_color = Color("#fff0d4")
	sunlight.light_energy = 0.38
	sunlight.shadow_enabled = true
	add_child(sunlight)
	_island()
	_landmarks()
	van = _prop(preload("res://assets/map/LS_VAN.glb"), 0, 0, 0.76)
	for x in [-0.76, 0.76]:
		for z in [-0.55, 0.55]:
			var wheel := WHEEL.instantiate() as Node3D
			van.add_child(wheel)
			wheel.position = Vector3(x, 0.30, z)
			wheel.scale = Vector3(1.84, 1.84, 1.25)
			wheels.append(wheel)
	for x in STOPS:
		var mast := _prop(preload("res://assets/map/LS_FLAG_BASE.glb"), x - 0.47, -0.85, 0.74)
		mast.add_child(preload("res://assets/map/LS_FLAG_NORMAL.glb").instantiate())
		markers.append(mast)


func select(index: int) -> void:
	if selected == index:
		return
	if trip:
		trip.kill()
	for i in markers.size():
		markers[i].scale = Vector3.ONE * (0.85 if i == index else 0.61)
	if selected < 0:
		van.position.x = STOPS[index]
	else:
		trip = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		trip.tween_method(_move_van, van.position.x, STOPS[index], 0.72)
	selected = index


func _move_van(x: float) -> void:
	var distance := x - van.position.x
	van.position.x = x
	for wheel in wheels:
		wheel.rotation.z -= distance / 0.228


func _island() -> void:
	var groups: Array[PackedVector3Array] = []
	for color in COLORS:
		groups.append(PackedVector3Array())
	for row in range(-5, 6):
		for col in range(-6, 7):
			var x := (col + 0.5 * (row & 1)) * STEP
			var z := row * RADIUS * 1.5
			var coast := absf(x) + maxf(0, absf(z) - 2.0) * 0.83
			if coast > 6.5:
				continue
			var variant := (col * col + row + col * row) & 1
			var type := variant if x < 0 else 2 + variant
			if row == 0 and absi(col) <= 4:
				type = 4
			if coast > 5.63 or absi(row) == 5:
				type = 5
			groups[type].append(Vector3(x, -0.85 if type == 5 else -0.47, z))
	for i in groups.size():
		var tile := CylinderMesh.new()
		tile.radial_segments = 6
		tile.top_radius = RADIUS * 0.995
		tile.bottom_radius = tile.top_radius
		tile.height = 0.94
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(COLORS[i])
		tile.material = material
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = tile
		batch.instance_count = groups[i].size()
		for j in groups[i].size():
			batch.set_instance_transform(j, Transform3D(Basis.IDENTITY, groups[i][j]))
		var group := MultiMeshInstance3D.new()
		group.multimesh = batch
		add_child(group)


func _landmarks() -> void:
	_prop(preload("res://assets/map/LS_SP_ROCKET.glb"), -3.66, -2.63, 0.94, -0.31)
	_prop(preload("res://assets/map/LS_SP_DOME.glb"), -1.24, -2.96, 0.74)
	_prop(preload("res://assets/map/LS_SP_ANTENNA.glb"), -4.67, -1.22, 0.56)
	_prop(preload("res://assets/map/LS_SP_CRYSTAL.glb"), -4.69, 1.24, 0.74)
	_prop(preload("res://assets/map/LS_SP_ROVER.glb"), -2.8, 3.16, 0.78, -0.31)
	_prop(preload("res://assets/map/LS_CS_RAMEN_STALL.glb"), 1.37, -2.6, 0.8, 0.15)
	_prop(preload("res://assets/map/LS_CS_SHOP_B.glb"), 3.73, -2.2, 0.73, -0.32)
	_prop(preload("res://assets/map/LS_CS_SUSHI_CART.glb"), 1.53, 3.03, 0.74, -0.34)
	_prop(preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb"), 4.67, 0.84, 0.96)
	_prop(preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb"), 3.55, 2.83, 0.81)
	_prop(preload("res://assets/map/LS_WINDMILL.glb"), 0.22, 3.43, 0.53)
	for i in [-1, 1]:
		_prop(preload("res://assets/map/LS_PROP_LAMP.glb"), i * 3.85, -0.66, 0.55)
		_prop(preload("res://assets/map/LS_PROP_BUSH.glb"), i * 0.55, 1.16, 0.65)
		_prop(preload("res://assets/map/LS_PINE.glb"), i * 0.36, -1.24, 0.55)
		_prop(preload("res://assets/map/LS_ROCK.glb"), i * 4.3, 2.28, 0.68)


func _prop(scene: PackedScene, x: float, z: float, factor: float, yaw := 0.0) -> Node3D:
	var prop := scene.instantiate() as Node3D
	prop.position = Vector3(x, 0, z)
	prop.scale = Vector3.ONE * factor
	prop.rotation.y = yaw
	add_child(prop)
	return prop
