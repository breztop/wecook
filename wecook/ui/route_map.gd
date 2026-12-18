extends "res://ui/diorama.gd"

const STOPS := [-4.5, 4.5]
const WHEEL := preload("res://assets/map/LS_VAN_WHEEL.glb")
const ROCK := preload("res://assets/map/LS_ROCK.glb")
const PINE := preload("res://assets/map/LS_PINE.glb")
const FLOWER := preload("res://assets/map/LS_PROP_FLOWER.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const TREE := preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb")

var van: Node3D
var wheels: Array[Node3D] = []
var selected := -1
var trip: Tween


func _ready() -> void:
	light_stage(10.45, 0.74, Vector3(0, 0, 0.68))
	sea(-0.86, 35)
	for side: int in [-1, 1]:
		_island(side)
		_neighborhood(side)
	_road()
	van = prop(preload("res://assets/map/LS_VAN.glb"), Vector3.ZERO, 1.01)
	for x in [-0.76, 0.76]:
		for z in [-0.55, 0.55]:
			var wheel := WHEEL.instantiate() as Node3D
			van.add_child(wheel)
			wheel.position = Vector3(x, 0.30, z)
			wheel.scale = Vector3(1.84, 1.84, 1.25)
			wheels.append(wheel)


func select(index: int) -> void:
	if selected == index:
		return
	if trip:
		trip.kill()
	if selected < 0:
		_move_van(STOPS[index])
	else:
		trip = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		trip.tween_method(_move_van, van.position.x, STOPS[index], 0.8)
	selected = index


func _move_van(x: float) -> void:
	var distance := x - van.position.x
	van.position = Vector3(x, 0.07, 0.34)
	van.rotation.z = sin(x * 6) * 0.025
	for wheel in wheels:
		wheel.rotation.z -= distance / 0.228


# Cross-section from the foam skirt to the grassy crown. The rings share a
# coastline so the beach, cliff and rounded turf meet without visible cracks.
func _island(side: int) -> void:
	const SEGMENTS := 64
	var turf := "92cb69" if side > 0 else "82bfb3"
	var rings := [
		[1.115, -0.85, "b8fff3"], [1.08, -0.83, "f3cc86"], [1.025, -0.69, "eaa95c"],
		[1.00, -0.66, "9b664a"], [0.989, -0.33, "c28960"], [1.005, -0.29, "75a450"],
		[1.012, -0.16, turf], [0.996, -0.067, turf], [0.955, 0.0, turf], [0.001, 0.0, turf],
	]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings.size():
		for i in SEGMENTS:
			var a := TAU * i / SEGMENTS
			var r: float = rings[j][0] * (1.0 + 0.045 * sin(5 * a + side) + 0.028 * cos(9 * a))
			mesh.set_color(Color(rings[j][2]))
			mesh.add_vertex(Vector3(side * 4.63 + 3.84 * r * cos(a), rings[j][1], 4.45 * r * sin(a)))
			if j > 0:
				var v := j * SEGMENTS + i
				var next := j * SEGMENTS + (i + 1) % SEGMENTS
				for k in [v - SEGMENTS, next - SEGMENTS, v, v, next - SEGMENTS, next]:
					mesh.add_index(k)
	mesh.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = mesh.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	land.material_override = paint
	add_child(land)


func _road() -> void:
	for side: int in [-1, 1]:
		var x := side * 4.5
		block(Vector3(side * 2.97, 0.018, 0.34), Vector3(3.1, 0.046, 1.91), "ecc180")
		drum(Vector3(x, 0.024, 0.34), Vector3(3.25, 0.053, 2.46), "ffdf9f")
		for i in 3:
			block(Vector3(side * (1.87 + i * 0.46), 0.054, 0.34), Vector3(0.26, 0.013, 0.074), "fff7d3")
		for i in 2:
			prop(preload("res://assets/map/LS_PROP_LAMP.glb"),
					Vector3(side * (1.85 + i * 4.46), 0, -0.77), 0.62)
	for i in range(-6, 7):
		block(Vector3(i * 0.25, -0.033, 0.34), Vector3(0.233, 0.19, 1.96),
				"e09255" if i % 2 else "dc7b47")
	for z in [-0.67, 1.35]:
		block(Vector3(0, 0.31, z), Vector3(3.34, 0.09, 0.11), "a33629")
		for x in [-1.52, -0.52, 0.52, 1.52]:
			drum(Vector3(x, -0.21, z), Vector3(0.18, 1.43, 0.18), "bd5432")
			drum(Vector3(x, 0.49, z), Vector3(0.215, 0.089, 0.215), "ffbc43")


func _neighborhood(side: int) -> void:
	if side < 0:
		prop(preload("res://assets/map/LS_SP_ROCKET.glb"), Vector3(-6.19, 0, -1.91), 0.94, -0.31)
		prop(preload("res://assets/map/LS_SP_DOME.glb"), Vector3(-3.39, 0, -2.33), 0.74)
		prop(preload("res://assets/map/LS_SP_ANTENNA.glb"), Vector3(-7.15, 0, 0.65), 0.58)
		prop(preload("res://assets/map/LS_SP_ROVER.glb"), Vector3(-5.31, 0, 2.69), 0.85, -0.34)
		for p in [Vector3(-6.94, 0, 2.23), Vector3(-2.67, 0, 1.83), Vector3(-4.9, 0, -3.39)]:
			prop(preload("res://assets/map/LS_SP_CRYSTAL.glb"), p, 0.67)
	else:
		prop(preload("res://assets/map/LS_CS_RAMEN_STALL.glb"), Vector3(3.25, 0, -2.31), 0.94, 0.19)
		prop(preload("res://assets/map/LS_CS_SHOP_B.glb"), Vector3(6.12, 0, -2.22), 0.86, -0.31)
		prop(preload("res://assets/map/LS_CS_SUSHI_CART.glb"), Vector3(3.18, 0, 2.48), 1, -0.25)
		prop(preload("res://assets/map/LS_CS_LANTERN_STRING.glb"), Vector3(5.32, 0, 2.84), 0.64)
		for p in [Vector3(6.03, 0, 2.34), Vector3(7.48, 0, 0.46), Vector3(4.43, 0, -3.58)]:
			prop(TREE, p, 1.04)
	for i in 12:
		var a := (i + 0.42) * TAU / 12
		var x := side * (4.6 + 3.41 * cos(a))
		var z := 3.89 * sin(a)
		if absf(z - 0.34) > 1.05:
			prop(BUSH if i % 3 else PINE, Vector3(x, 0, z), 0.76 if i % 3 else 0.53, a)
			prop(FLOWER, Vector3(x - side * 0.32, 0, z + 0.18), 0.97, -a)
	for pos in [Vector3(1.41, -0.87, 3.57), Vector3(0.92, -0.87, -3.82), Vector3(8.43, -0.87, 2.48)]:
		pos.x *= side
		prop(ROCK, pos, 0.89)
		prop(ROCK, pos + Vector3(0.35, 0, 0.58), 0.58, 0.64)
	# Distant islets fill the horizon beyond the playable route.
	oval(Vector3(side * 7.87, -0.88, -6.43), Vector3(5.45, 1.26, 3.98), "77bb76")
	for i in 4:
		prop(PINE, Vector3(side * (6.79 + 0.64 * i), -0.38, -6.01 - 0.63 * (i % 2)), 0.68)
