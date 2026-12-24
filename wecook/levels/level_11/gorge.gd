extends "res://levels/shared/mine_scenery.gd"

const ROCK := preload("res://assets/map/LS_ROCK.glb")
const ORE := preload("res://assets/map/LS_MN_ORE.glb")


func _ready() -> void:
	super._ready()
	# Cover the distant lava layer under the open shaft only.
	art.box(Vector3(0, -1.34, 0), Vector3(2.48, 0.18, 20), "110e20")
	for side in [-1, 1]:
		_bank(side)
		_supports(side)
	_rail()
	_rope(-3.68)
	_rope(3.94)
	_fracture(Vector3(6.34, 0.04, 3.34))
	_fracture(Vector3(-1.76, 0.04, -2.72))
	art.prop(preload("res://assets/map/LS_MN_CART.glb"), Vector3(6.87, 0.94, -6.75), 1.74, -0.56)
	art.prop(preload("res://assets/map/LS_MN_SIGN.glb"), Vector3(-9.98, 1.52, 3.74), 1.53, 0.43)
	for side in [-1, 1]:
		_miner(Vector3(2.65 + 1.52 * side, 0.65, -7.41))


func _bank(side: int) -> void:
	var at := Vector3(side * 5.31, 0.028, 0)
	art.box(at, Vector3(8.24, 0.012, 11.76), "d18b50")
	for i in 19:
		var z := (i - 9) * 0.65
		var outcrop := Vector3(side * (1.32 + 0.16 * sin(i * 3.7)), -0.33, z)
		art.prop(ROCK, outcrop, 0.92 + 0.24 * cos(i * 4.72), i * 1.15)
		if i % 3 != 0:
			continue
		for j in 5:
			var offset := Vector3(side * (0.22 + 0.86 * absf(sin(i + j * 1.7))), 0.378, sin(i + j) * 0.51)
			var width := 0.16 + 0.15 * absf(cos(j * 4.3 + i))
			var chip := art.box(outcrop + offset, Vector3(width, 0.057, width * 0.73),
				"efb776" if j % 2 else "aa6641")
			chip.rotation.y = i + j * 0.62
	for i in 8:
		var x := side * (1.42 + i * 1.11)
		art.prop(ROCK, Vector3(x, -0.38, 6.32), 1.42 + sin(i) * 0.38, i * 1.3)
		if i % 3 == 1:
			art.prop(ORE, Vector3(x, 0.63, -6.65), 1.26, i * 0.81)


func _rail() -> void:
	for i in 32:
		var x := (i - 15.5) * 0.59
		var plank := Vector3(x, 0.088, 0.59)
		art.box(plank, Vector3(0.53, 0.045, 1.12), "c07a42" if i % 2 else "ad5e30")
		for side in [-1, 1]:
			var fastener := plank + Vector3(0, 0.035, side * 0.37)
			art.orb(fastener, Vector3(0.082, 0.037, 0.082), "553737")
	for side in [-1, 1]:
		var at := Vector3(0, 0.13, 0.59 + 0.51 * side)
		art.box(at, Vector3(18.88, 0.058, 0.083), "70504a")
		art.box(at + Vector3.UP * 0.032, Vector3(18.88, 0.018, 0.06), "d8aa77")
		for x in [-1.16, 1.16]:
			var end := Vector3(x, 0.14, at.z)
			art.beam(end - Vector3.UP * 1.34, end - Vector3.UP * 0.22, 0.18, "70392c")
			art.beam(end - Vector3.UP * 1.03, Vector3(0, -0.18, at.z), 0.13, "995032")
			art.orb(end + Vector3.BACK * side * 0.15, Vector3.ONE * 0.16, "ffb237", true)
		art.box(Vector3(0, -0.18, 0.59 + side * 0.49), Vector3(3.17, 0.26, 0.21), "66332a")


func _supports(side: int) -> void:
	for z in [-5.6, -2.3, 2.43, 5.47]:
		var at := Vector3(side * 9.84, 0, z)
		art.box(at, Vector3(0.54, 4.23, 0.54), "6b3928")
		for y in [0.35, 1.49]:
			art.box(at + Vector3.UP * y, Vector3(0.58, 0.18, 0.59), "402531")
		art.beam(at + Vector3.UP * 0.96, at + Vector3(0, 1.99, 1.08), 0.25, "97552b")
		var light := at + Vector3(-side * 0.37, 1.31, 0)
		art.orb(light, Vector3(0.37, 0.6, 0.37), "ffba32", true)
		for dy in [-0.31, 0.31]:
			art.box(light + Vector3.UP * dy, Vector3(0.42, 0.09, 0.43), "421f23")
		art.lamp(light + Vector3.UP * 0.23, "ff8c27", 4.62).light_energy = 2.16
	art.box(Vector3(side * 9.84, 2.04, 0), Vector3(0.48, 0.34, 12.9), "81412a")


func _rope(z: float) -> void:
	for side in [-1, 1]:
		var post := Vector3(side * 1.27, 0.48, z)
		art.box(post, Vector3(0.16, 1.0, 0.16), "78402a")
		art.box(post + Vector3.UP * 0.38, Vector3(0.2, 0.13, 0.2), "d49b50")
	var last := Vector3(-1.27, 0.86, z)
	for i in range(1, 11):
		var point := Vector3(-1.27 + i * 0.254, 0.86 - 0.52 * sin(i * PI / 10), z)
		art.beam(last, point, 0.046, "dfad71")
		last = point


func _fracture(center: Vector3) -> void:
	# Shallow, walkable cave-in with offset rock lips and exposed timbers.
	for i in 6:
		var gap := center + Vector3((i - 2.5) * 0.29, 0.005, sin(i * 2.3) * 0.19)
		art.box(gap, Vector3(0.46, 0.016, 0.64), "36202a").rotation.y = i * 0.52
		art.box(gap + Vector3(0, 0.026, 0.34), Vector3(0.29, 0.048, 0.19), "9b5839").rotation.y = i
		if i % 2 == 0:
			art.box(gap + Vector3.UP * 0.033, Vector3(0.13, 0.048, 0.78), "d49b50").rotation.y = -0.43


func _miner(at: Vector3) -> void:
	art.orb(at, Vector3(0.68, 0.91, 0.64), "31716a")
	art.orb(at + Vector3.UP * 0.5, Vector3.ONE * 0.56, "fab177")
	art.orb(at + Vector3.UP * 0.69, Vector3(0.67, 0.42, 0.67), "ffa50c")
	art.ring(at + Vector3.UP * 0.6, 0.35, 0.04, "ffcb4c")
	art.orb(at + Vector3(0, 0.72, 0.32), Vector3.ONE * 0.18, "ffed9e", true)
	for side in [-1, 1]:
		art.orb(at + Vector3(side * 0.1, 0.49, 0.27), Vector3.ONE * 0.056, "3d2128")
	art.beam(at + Vector3(0.36, -0.21, 0), at + Vector3(0.57, 0.83, 0), 0.077, "ac602e")
	art.beam(at + Vector3(0.26, 0.87, 0), at + Vector3(0.86, 0.75, 0), 0.096, "827981")
