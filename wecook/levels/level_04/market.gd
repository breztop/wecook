extends "res://kitchen/world/stage_art.gd"

const PITCH := 1.18
var fires: Array[OmniLight3D] = []


func _ready() -> void:
	var street := preload("res://levels/shared/night_market.tscn").instantiate()
	add_child(street)
	street.get_node("Silhouette").position.z -= 3.1
	for i in range(-9, 10):
		box(Vector3(i * 1.6, -0.77, -7.9), Vector3(0.86, 0.02, 0.09), "efd9bc")
	for i in 7:
		box(Vector3(7.6, -0.76, -6.5 - i * 0.45), Vector3(2.6, 0.03, 0.22), "e3cfdb")
	_tile_floor()
	_walls()
	_sign()
	_service()
	for hearth in [$"../WestHearth", $"../EastHearth"]:
		_fire(hearth)
	# Keep placed dishes on the exposed half-tile ledge outside the masonry.
	for station in $"../../Stations".get_children():
		var center := Vector3(signf(station.position.x) * 2.95, 0, 0)
		var d: Vector3 = station.position - center
		if is_equal_approx(maxf(absf(d.x), absf(d.z)), 1.77):
			station.get_node("Visual/Honey").material_override = paint("ffcf84")
			station.get_node("ItemAnchor").position += Vector3(
				signf(d.x) if absf(d.x) > 1 else 0, 0, signf(d.z) if absf(d.z) > 1 else 0
			) * 0.31


func _tile_floor() -> void:
	var tile := BoxMesh.new()
	tile.size = Vector3(0.284, 0.01, 0.284)
	tile.material = paint("8c91a9")
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tile
	batch.instance_count = 60 * 36
	box(Vector3(0, 0.024, -0.59), Vector3(17.7, 0.004, 10.62), "565365")
	for x in 60:
		for z in 36:
			var p := Vector3((x - 29.5) * PITCH / 4, 0.031, (z - 19.5) * PITCH / 4)
			batch.set_instance_transform(x * 36 + z, Transform3D(Basis.IDENTITY, p))
	var floor_mesh := MultiMeshInstance3D.new()
	floor_mesh.multimesh = batch
	add_child(floor_mesh)


func _walls() -> void:
	box(Vector3(0, 0.54, -6.08), Vector3(18.4, 2.16, 0.36), "992232")
	box(Vector3(0, 1.65, -6.08), Vector3(18.5, 0.13, 0.49), "3d192b")
	for side in [-1, 1]:
		var x: float = side * 9.03
		box(Vector3(x, 0.52, -0.59), Vector3(0.36, 2.04, 10.82), "a52634")
		box(Vector3(x, 1.56, -0.59), Vector3(0.43, 0.14, 10.82), "411428")
		for z in [-5.7, -2.65, 1.7, 4.37]:
			var at := Vector3(x, 1.14, z)
			box(at, Vector3(0.56, 1.8, 0.55), "71182b")
			box(at + Vector3.UP * 0.94, Vector3(0.66, 0.12, 0.67), "361827")
			orb(at + Vector3(-side * 0.31, 0.32, 0), Vector3(0.33, 0.43, 0.4), "ffb555", true)
			lamp(at + Vector3(-side * 0.65, 0.55, 0), "ff883e", 3.8)
		lamp(Vector3(side * 10.4, 1.5, -3.7), "ee4bfa", 6.0).light_energy = 4
		var poster := Vector3(side * 4.08, 1.07, -5.87)
		box(poster, Vector3(0.69, 0.99, 0.05), "ffcd93")
		orb(poster + Vector3.UP * 0.13, Vector3(0.47, 0.47, 0.09), "c93730")
		box(poster + Vector3(0, -0.27, 0.04), Vector3(0.4, 0.05, 0.02), "522733")
		box(Vector3(side * 7.5, 1.45, -5.8), Vector3(1.58, 0.1, 0.13), "442030")
		for i in 4:
			var blade := Vector3(side * 7.5 + (i - 1.5) * 0.33, 1.28, -5.72)
			box(blade, Vector3(0.18, 0.34, 0.04), "b3b6bf")
			box(blade + Vector3.UP * 0.28, Vector3(0.09, 0.23, 0.07), "583030")


func _sign() -> void:
	var at := Vector3(0, 2.07, -6.09)
	box(at, Vector3(6.65, 1.27, 0.32), "172049")
	for side in [-1, 1]:
		box(at + Vector3(0, side * 0.55, 0.18), Vector3(6.55, 0.04, 0.06), "684cff", true)
		lamp(at + Vector3(side * 1.85, 0, 0.82), "3584ff", 4.5).light_energy = 3.4
	var title := Label3D.new()
	title.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	title.text = "NIGHT   SUSHI"
	title.font_size = 96
	title.pixel_size = 0.0108
	title.modulate = Color("61faff")
	title.outline_modulate = Color("2657d9")
	title.outline_size = 13
	title.position = at + Vector3.BACK * 0.2
	add_child(title)
	_bamboo(Vector3(0, 0, -5.3), 4)


func _bamboo(at: Vector3, count: int) -> void:
	for i in count:
		var root := at + Vector3((i - (count - 1) * 0.5) * 0.24, 0, 0)
		var tip := root + Vector3(sin(i * 2.6) * 0.17, 1.4 + cos(i * 1.3) * 0.32, 0)
		beam(root, tip, 0.13, "96ae49" if i % 2 else "677f32")
		for ratio in [0.55, 0.84]:
			box(root.lerp(tip, ratio), Vector3(0.16, 0.055, 0.16), "c3cb61")


func _service() -> void:
	# Only the three service stations extend past the tiled floor.
	box(Vector3(0, -0.43, 5.31), Vector3(3.6, 0.76, 1.22), "61302b")
	for side in [-1, 1]:
		var at := Vector3(side * 5.35, 0, 5.16)
		box(at, Vector3(7.04, 1.26, 0.72), "632331")
		box(at + Vector3.UP * 0.6, Vector3(7.08, 0.12, 0.79), "f3ad65")
		_bamboo(at, 28)
		for i in 3:
			var guest := Vector3(side * (2.9 + i * 1.98), 0, 6.39)
			orb(guest, Vector3(0.91, 1.16, 0.76), ["367796", "f18c42", "9362af"][i])
			orb(guest + Vector3.UP * 0.67, Vector3.ONE * 0.7, "ffbc82")
			orb(guest + Vector3(0, 0.85, 0.09), Vector3(0.77, 0.51, 0.73), "412235")


func _fire(hearth: Node3D) -> void:
	for child in hearth.art.get_children():
		if child is OmniLight3D:
			fires.append(child)
	var sparks := CPUParticles3D.new()
	sparks.amount = 22
	sparks.lifetime = 1.1
	sparks.direction = Vector3.UP
	sparks.spread = 18
	sparks.gravity = Vector3.UP * 0.43
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.55
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.7, 0.07, 0.7)
	var ember := BoxMesh.new()
	ember.size = Vector3(0.035, 0.091, 0.035)
	ember.material = paint("ffd875", true)
	sparks.mesh = ember
	sparks.position.y = 1.57
	hearth.add_child(sparks)


func _process(_delta: float) -> void:
	var t: float = get_parent().clock
	for i in fires.size():
		fires[i].light_energy = 3.6 + sin(t * 9.1 + i) * 0.38 + sin(t * 16.3 + 2 * i) * 0.19
