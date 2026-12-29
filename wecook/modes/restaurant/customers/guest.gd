extends Node3D
## Cosmetic rig. One shared mesh per shape and one material per palette color,
## irrespective of restaurant population. Root position remains service-owned.
const SHIRTS = ["e88950", "4886ac", "c95162", "56755a", "8a699f", "dfa93d"]
const HAIR = ["472b27", "e1a450", "452925", "a4482d", "382c39", "84786e"]
const PANTS = ["333a50", "53483e", "35465a", "3d5053", "4d3e54", "625844"]
const SKIN = ["f2b684", "b67551", "ffcb98"]
static var _materials: Dictionary = {}
static var _sphere: SphereMesh
static var _rounded: CapsuleMesh
@onready var body: Node3D = $Body
@onready var arms: Array[Node3D] = [$Body/LeftShoulder,$Body/RightShoulder]
@onready var thighs: Array[Node3D] = [$Body/LeftHip,$Body/RightHip]
@onready var shins: Array[Node3D] = [$Body/LeftHip/Knee,$Body/RightHip/Knee]
var phase := 0.0
var index := 0

static func _material(tint: String) -> StandardMaterial3D:
	if not _materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = .85
		_materials[tint] = mat
	return _materials[tint]

static func _mesh(shape: String) -> Mesh:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radial_segments = 12
		_sphere.rings = 6
		_rounded = CapsuleMesh.new()
		_rounded.radius = .5
		_rounded.height = 1.5
		_rounded.radial_segments = 12
		_rounded.rings = 4
	match shape:
		"capsule": return _rounded
	return _sphere

func _part(parent: Node3D, pos: Vector3, size: Vector3, tint: String, shape := "sphere") -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = _mesh(shape)
	obj.material_override = _material(tint)
	obj.position = pos
	obj.scale = size
	parent.add_child(obj)
	return obj

func setup(i: int) -> void:
	index = posmod(i, SHIRTS.size())
	phase = float(index) * .71
	var skin: String = SKIN[index % SKIN.size()]
	var shirt: String = SHIRTS[index]
	var hair: String = HAIR[index]
	var pants: String = PANTS[index]
	_part(body,Vector3(0,.76,0),Vector3(.55,.36,.39),shirt,"capsule")
	_part(body,Vector3(0,.51,0),Vector3(.43,.23,.35),pants)
	_part(body,Vector3(0,1.14,0),Vector3(.60,.61,.56),skin)
	_part(body,Vector3(0,1.33,-.055),Vector3(.63,.31,.62),hair)
	# Side fringe and alternating bun give the silhouettes actual variation.
	_part(body,Vector3(-.19,1.29,.10),Vector3(.25,.22,.32),hair)
	if index % 2:
		_part(body,Vector3(.12,1.48,-.12),Vector3(.24,.24,.25),hair)
	for side in [-1,1]:
		_part(body,Vector3(.125*side,1.15,.255),Vector3(.046,.075,.035),"382735")
		_part(body,Vector3(.25*side,1.12,0),Vector3(.14,.19,.14),skin)
	_part(body,Vector3(0,1.065,.268),Vector3(.11,.045,.04),"945039")
	# Torso, sleeves, hands and trousers are distinct, rather than feet on spheres.
	for b in 2:
		_part(arms[b],Vector3(0,-.086,0),Vector3(.155,.16,.16),shirt,"capsule")
		_part(arms[b],Vector3(0,-.225,.018),Vector3(.12,.21,.12),skin,"capsule")
		_part(thighs[b],Vector3(0,-.12,0),Vector3(.19,.23,.19),pants,"capsule")
		_part(shins[b],Vector3(0,-.105,0),Vector3(.16,.17,.16),pants,"capsule")
		_part(shins[b],Vector3(0,-.205,.06),Vector3(.19,.14,.33),"323047")
	pose(false,false,0,false)

func pose(seated: bool, eating: bool, delta: float, walking := true) -> void:
	phase += delta * (4.0 if seated else (12.0 if walking else 2.0))
	body.position.y = (-.035 if seated else 0.0) + absf(sin(phase)) * (.006 if seated else (.025 if walking else .004))
	body.rotation.x = .045 * absf(sin(phase)) if eating else 0.0
	for b in 2:
		var swing := sin(phase + b * PI)
		thighs[b].rotation.x = -PI*.48 if seated else (.36*swing if walking else 0.0)
		shins[b].rotation.x = PI*.48 if seated else (.18*maxf(0.0,-swing) if walking else 0.0)
		arms[b].rotation.x = (-.72-.30*sin(phase) if b == 1 and eating else -.60) if seated else (-.35*swing if walking else 0.0)
