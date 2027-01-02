extends "res://kitchen/world/stage_device.gd"

const CLOSED := 12.0
const TURN := 5.0
const OPEN := 6.0
const HALF_CYCLE := CLOSED + OPEN + TURN * 2


func turntable_angle(seconds: float) -> float:
	if not owner.co_op:
		return super.turntable_angle(seconds)
	# The horizontal row closes both passages. Each half turn swaps the end pans.
	var t := fposmod(seconds, HALF_CYCLE)
	var opening := smoothstep(CLOSED, CLOSED + TURN, t)
	var closing := smoothstep(HALF_CYCLE - TURN, HALF_CYCLE, t)
	return floorf(seconds / HALF_CYCLE) * PI + (opening + closing) * PI / 2

# The fixed perimeter lights show the actual movement, not a separate clock.
# Amber = divided, yellow = about to rotate, red = rotating, green = open.
const SIGNAL_COLORS := preload("res://kitchen/world/campaign_deck.gd").SIGNAL_COLORS
const PHASE_COLORS := [Color("#db883d"),SIGNAL_COLORS[1],SIGNAL_COLORS[2],SIGNAL_COLORS[0]]
var phase_material: StandardMaterial3D
var phase_state := -1

func _ready() -> void:
	super._ready()
	# The 32 fixed rim segments use the same mesh/material. Keep their
	# original transforms and shadow policy, separate from the moving arm.
	preload("res://kitchen/world/static_mesh_batch.gd").batch_region(base,0.0,3)
	phase_material = StandardMaterial3D.new()
	phase_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lens := BoxMesh.new()
	lens.size = Vector3(.52,.11,.21)
	lens.material = phase_material
	var lenses := MultiMesh.new()
	lenses.transform_format = MultiMesh.TRANSFORM_3D
	lenses.mesh = lens
	lenses.instance_count = 8
	for i in 8:
		var angle := (i+.5)*TAU/8.0
		var basis := Basis(Vector3.UP, angle)
		lenses.set_instance_transform(i,Transform3D(basis,basis*Vector3(0,.15,3.53)))
	var panel := MultiMeshInstance3D.new()
	panel.name = "PhaseLights"
	panel.multimesh = lenses
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)

func phase_at(seconds: float) -> int:
	var angle := turntable_angle(seconds)
	if absf(angle-turntable_angle(maxf(0,seconds-.05))) > .001:
		return 2
	if absf(turntable_angle(seconds+.85)-angle) > .012:
		return 1
	return 3 if absf(sin(angle)) > .97 else 0

func seek(seconds: float) -> void:
	super.seek(seconds)
	var next := phase_at(seconds)
	if phase_material and next != phase_state:
		phase_state = next
		phase_material.albedo_color = PHASE_COLORS[next]
