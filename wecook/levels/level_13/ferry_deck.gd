extends "res://kitchen/world/campaign_deck.gd"

## Level 13's original 1.92-second travelling legs are unchanged; the
## docking windows each gain 1.2s (2.08 -> 3.28), independently of frame rate.
const DOCK_SECONDS := 3.28
const LEG_SECONDS := 1.92
const CYCLE_SECONDS := 2.0 * (DOCK_SECONDS + LEG_SECONDS)

func offset(seconds: float) -> Vector3:
	var phase := fposmod(seconds + delay + DOCK_SECONDS*.5, CYCLE_SECONDS)
	if phase < DOCK_SECONDS:
		return Vector3.ZERO
	phase -= DOCK_SECONDS
	if phase < LEG_SECONDS:
		return travel * smoothstep(0.0,1.0,phase/LEG_SECONDS)
	phase -= LEG_SECONDS
	if phase < DOCK_SECONDS:
		return travel
	phase -= DOCK_SECONDS
	return travel * (1.0-smoothstep(0.0,1.0,phase/LEG_SECONDS))

enum Dock { CENTER, BAKEHOUSE, LEAVE_CENTER, LEAVE_BAKEHOUSE, MOVING }
const DOCK_COLORS := [SIGNAL_COLORS[0],SIGNAL_COLORS[1],SIGNAL_COLORS[2],Color("#754c3b")]
var dock_state := Dock.MOVING
var dock_lights: MultiMesh

func _ready() -> void:
	super._ready()
	var lamp := BoxMesh.new()
	lamp.size = Vector3(.17,.115,.42)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	lamp.material = material
	dock_lights = MultiMesh.new()
	dock_lights.transform_format = MultiMesh.TRANSFORM_3D
	dock_lights.use_colors = true
	dock_lights.mesh = lamp
	dock_lights.instance_count = 4
	for i in 4:
		dock_lights.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3((-1 if i<2 else 1)*(extent.x-.10),.11,(-1 if i%2==0 else 1)*.45)))
	var panel := MultiMeshInstance3D.new()
	panel.name = "DockLights"
	panel.multimesh=dock_lights
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)

func dock_phase(seconds: float) -> int:
	var p := fposmod(seconds+delay+DOCK_SECONDS*.5,CYCLE_SECONDS)
	if p < DOCK_SECONDS:
		return Dock.LEAVE_CENTER if DOCK_SECONDS-p<=.85 else Dock.CENTER
	if p >= DOCK_SECONDS+LEG_SECONDS and p < 2*DOCK_SECONDS+LEG_SECONDS:
		return Dock.LEAVE_BAKEHOUSE if 2*DOCK_SECONDS+LEG_SECONDS-p<=.85 else Dock.BAKEHOUSE
	return Dock.MOVING

func seek(seconds: float) -> void:
	super.seek(seconds)
	var next := dock_phase(seconds)
	if dock_lights and (next!=dock_state or seconds==0.0):
		dock_state=next
		for i in 4:
			var side:=0 if i<2 else 1
			var shade:=2 if next==Dock.MOVING else 3
			if next==Dock.CENTER and side==0 or next==Dock.BAKEHOUSE and side==1:shade=0
			elif next==Dock.LEAVE_CENTER and side==0 or next==Dock.LEAVE_BAKEHOUSE and side==1:shade=1
			dock_lights.set_instance_color(i,DOCK_COLORS[shade])
