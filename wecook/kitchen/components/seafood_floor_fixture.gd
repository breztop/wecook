extends "res://kitchen/world/kitchen_station.gd"
## Dedicated floor-scale art, inherited authoritative kinds and rules are unchanged.
@export var floor_fixture:PackedScene
@export var item_scale:=1.0
@export var live_display:PackedScene
@export var live_display_scale:=3.4
# Authored shoreline pools can keep the normal focus color while replacing
# the opaque full-floor highlight with a narrow noninteractive perimeter.
@export var outline_focus := false
const ProcessFX := preload("res://assets/equipment/seafood/effects/seafood_process_effect.tscn")
func _ready()->void:
	super._ready()
	if floor_fixture==null:return
	for child in $Visual.get_children():child.free()
	var fixture:=floor_fixture.instantiate() as Node3D
	$Visual.add_child(fixture)
	if kind==State.Kind.CATCH:
		capture_machine=fixture
		item_view.position=to_local(fixture.get_node("FoodAnchor").global_position)
		item_view.scale=Vector3.ONE*item_scale
		if outline_focus:
			selection.mesh=pool_focus_outline(reach_size)
			selection.position.y=.49 # above the authored .43m pool rim
			selection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif kind==State.Kind.RINSE:
		rinse_machine=fixture.get_node("RinseAppliance")
		rinse_dirty_anchor=to_local(rinse_machine.get_node("DirtyInputAnchor").global_position)
		rinse_clean_anchor=to_local(rinse_machine.get_node("CleanOutputAnchor").global_position)
		item_view.position=rinse_dirty_anchor
	elif fixture.has_node("FoodAnchor"):
		# Movable floor equipment originally uses the inner vessel marker;
		# retain that exact height (soup/grill differ by less than a cm).
		var anchor:=fixture.find_child("FoodAnchor",true,false) as Node3D if movable else fixture.get_node("FoodAnchor") as Node3D
		item_view.position=to_local(anchor.global_position)
	if live_display!=null and fixture.has_node("FoodAnchor"):
		var display:=live_display.instantiate() as Node3D
		fixture.get_node("FoodAnchor").add_child(display)
		display.scale=Vector3.ONE*live_display_scale
		item_view.hide()
	status.position=item_view.position+Vector3(0,.65,0)
	title.position=item_view.position+Vector3(0,.85,0)
	if not _preview:
		meter.position.y=item_view.position.y+(.42 if movable else .47)
	item_base_anchor=item_view.position

	# Only the new seafood floor appliances use this reusable display effect.
	process_fx = mount_process_fx(self,kind,item_view.position)

# The floor fixture's special presentation belongs to the same two appliances
# in every mode. Ordinary heat sources use service_effects, not a second emitter.
static func mount_process_fx(parent: Node3D, kind: int, anchor: Vector3) -> CPUParticles3D:
	if kind not in [State.Kind.STEAM,State.Kind.SEAFOOD_GRILL]:
		return null
	var fx := ProcessFX.instantiate() as CPUParticles3D
	fx.set("effect_type", 0 if kind == State.Kind.STEAM else 1)
	fx.position = anchor + Vector3.UP*.055
	parent.add_child(fx)
	return fx

func render_slot(state: State, focus_mask: int, smooth := false) -> void:
	super.render_slot(state, focus_mask, smooth)
	# The catch status already says "Catch seafood"/"Waiting for seafood".
	# Do not stack an identical title over the live item on these pools.
	if outline_focus and kind==State.Kind.CATCH:title.hide()
func render_content(slot:State.Slot,rules:State.Rules,elapsed:float,active:bool,rack_count:=-1,smooth:=false) -> float:
	var duration:=super.render_content(slot,rules,elapsed,active,rack_count,smooth)
	if process_fx:process_fx.call("set_active",active and duration>0)
	return duration

static func pool_focus_outline(footprint:Vector2)->ArrayMesh:
	# Four narrow opaque bars in a single mesh, no new physics shape.
	# The center remains completely transparent to the authored pool art.
	var outer:=footprint+Vector2.ONE*.10
	var width:=.060
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		var horizontal:=BoxMesh.new()
		horizontal.size=Vector3(outer.x,.018,width)
		tool.append_from(horizontal,0,Transform3D(Basis.IDENTITY,Vector3(0,0,side*(outer.y-width)*.5)))
		var vertical:=BoxMesh.new()
		vertical.size=Vector3(width,.018,outer.y-2.0*width)
		tool.append_from(vertical,0,Transform3D(Basis.IDENTITY,Vector3(side*(outer.x-width)*.5,0,0)))
	return tool.commit()
