extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const BRASS := "ffb634"
const LAGOON := "19ad9d"
const RED := "e9483c"

var burner: MeshInstance3D


func dress(kind: State.Kind) -> void:
	match kind:
		State.Kind.STOVE:
			# The glowing ring sits between the stove top and pan.
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.392
			hoop.outer_radius = 0.472
			burner = _part(hoop, Vector3(0, 0.934, 0), "ff6938")
			burner.material_override.emission_enabled = true
			burner.material_override.emission = Color("ff592e")
			burner.visible = false
		State.Kind.HATCH:
			# Brass bell with a rim, plunger and dark pedestal.
			var base := Vector3(-0.55, 0.922, -0.26)
			_disc(base, 0.405, 0.068, "442537")
			var bell := SphereMesh.new()
			bell.radius = 0.176
			bell.height = 0.322
			bell.is_hemisphere = true
			_part(bell, base + Vector3.UP * 0.027, BRASS)
			_disc(base + Vector3.UP * 0.047, 0.376, 0.032, BRASS)
			_disc(base + Vector3.UP * 0.207, 0.057, 0.076, "683846")
			_disc(base + Vector3.UP * 0.252, 0.123, 0.05, BRASS)
			_stripe(RED)
		State.Kind.COUNTER:
			_stripe(LAGOON)
			_bottle(preload("res://assets/ingredients/bottle/F_BOTTLE_KETCHUP_RAW.glb"), -0.64, 2.62)
			_bottle(preload("res://assets/ingredients/bottle/F_BOTTLE_MUSTARD_RAW.glb"), -0.45, 2.19)
		State.Kind.PLATES:
			_stripe(BRASS)
			_disc(Vector3(0, 0.874, 0), 0.86, 0.025, LAGOON)
		State.Kind.SINK:
			for i in 6:
				var bubble := SphereMesh.new()
				bubble.radius = 0.05 + (i % 3) * 0.022
				bubble.height = 2 * bubble.radius
				_part(bubble, Vector3(-0.49 + 0.102 * (i % 3), 0.86, 0.24 - 0.118 * floorf(i / 3.0)),
						"8ae4e5" if i % 2 else "e9feff")
		State.Kind.PREP:
			_stripe(RED)


func _bottle(scene: PackedScene, x: float, factor: float) -> void:
	var bottle := scene.instantiate() as Node3D
	bottle.position = Vector3(x, 0.876, -0.35)
	bottle.scale = Vector3.ONE * factor
	add_child(bottle)


func _stripe(tone: String) -> void:
	var plank := BoxMesh.new()
	plank.size = Vector3(1.62, 0.092, 0.052)
	_part(plank, Vector3(0, 0.763, 0.573), tone)
	for side: int in [-1, 1]:
		var cap := SphereMesh.new()
		cap.radius = 0.031
		cap.height = 0.062
		_part(cap, Vector3(side * 0.715, 0.765, 0.598), BRASS)


func _disc(at: Vector3, diameter: float, height: float, tone: String) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = diameter / 2
	disc.bottom_radius = diameter / 2
	disc.height = height
	_part(disc, at, tone)


func _part(shape: PrimitiveMesh, at: Vector3, tone: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tone)
	mat.roughness = 0.36
	part.material_override = mat
	add_child(part)
	return part
