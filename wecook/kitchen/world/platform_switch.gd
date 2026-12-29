extends "res://kitchen/world/kitchen_station.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
var button: MeshInstance3D
var ready_color: StandardMaterial3D
var busy_color: StandardMaterial3D

func _ready() -> void:
	super._ready()
	var art := Art.new()
	$Visual.add_child(art)
	art.box(Vector3(0, .96, 0), Vector3(.92, .19, .76), "39404b")
	art.box(Vector3(0, 1.075, 0), Vector3(.84, .06, .68), "d8a362")
	art.ring(Vector3(0, 1.11, 0), .25, .035, "3b414a")
	var cap := CylinderMesh.new()
	cap.top_radius = .22
	cap.bottom_radius = .25
	cap.height = .14
	cap.radial_segments = 20
	button = art.shape(cap, Vector3(0, 1.16, 0), "56d397", true)
	ready_color = art.paint("56d397", true)
	busy_color = art.paint("e65d46", true)
	# Brass corner bolts on the control plate.
	for x in [-.34, .34]:
		for z in [-.25, .25]:
			art.orb(Vector3(x, 1.12, z), Vector3(.06, .035, .06), "f5d08f")

func render_slot(state: State, focus_mask: int, smooth := false) -> void:
	super.render_slot(state, focus_mask, smooth)
	var busy := State.platform_moving(state.slots[station_id].timer, state.elapsed)
	button.material_override = busy_color if busy else ready_color
	button.position.y = 1.12 if busy else 1.16
	status.hide()
