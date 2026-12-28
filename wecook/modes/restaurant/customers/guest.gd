extends Node3D
const SHIRTS = ["e88950", "4886ac", "c95162", "56755a", "8a699f", "dfa93d"]
const HAIR = ["472b27", "e1a450", "452925", "a4482d", "382c39", "ebe4cc"]
var body = Node3D.new()
var boots = []
var phase = 0.0


func ball(pos: Vector3, size: Vector3, tint: String):
	var obj = MeshInstance3D.new()
	var shape = SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 8
	obj.mesh = shape
	obj.scale = size
	obj.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	obj.material_override = mat
	body.add_child(obj)
	return obj


func _init(i: int):
	i %= 6
	add_child(body)
	var skin = ["f2b684", "b67551", "ffcb98"][i % 3]
	ball(Vector3(0, .57, 0), Vector3(.66, .79, .55), SHIRTS[i])
	ball(Vector3(0, 1.04, 0), Vector3(.72, .72, .7), skin)
	ball(Vector3(0, 1.26, -.07), Vector3(.79, .45, .75), HAIR[i])
	if i % 2:
		ball(Vector3(.12, 1.48, -.12), Vector3(.35, .33, .35), HAIR[i])
	for side in [-1, 1]:
		ball(Vector3(.15 * side, 1.04, .31), Vector3(.055, .095, .05), "332037")
		ball(Vector3(.32 * side, .61, .07), Vector3(.17, .4, .2), skin)
		boots.append(ball(Vector3(.15 * side, .15, .06), Vector3(.24, .3, .38), "323047"))


func pose(seated: bool, eating: bool, delta: float, walking := true):
	phase += delta * (3.0 if seated else (14.0 if walking else 2.5))
	body.position.y = (.23 if seated else 0.0) + absf(sin(phase)) * (.02 if seated else (.065 if walking else .008))
	body.rotation.x = .19 * absf(sin(phase)) if eating else 0.0
	for b in 2:
		boots[b].position.z = .33 if seated else .06 + (.16 if walking else 0.0) * sin(phase + b * PI)
