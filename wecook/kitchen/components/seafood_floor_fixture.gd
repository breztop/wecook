extends "res://kitchen/world/kitchen_station.gd"
## Dedicated floor-scale art, inherited authoritative kinds and rules are unchanged.
@export var floor_fixture:PackedScene
@export var item_scale:=1.0
@export var live_display:PackedScene
@export var live_display_scale:=3.4
const ProcessFX := preload("res://assets/equipment/seafood/effects/seafood_process_effect.tscn")
var process_fx: CPUParticles3D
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
	elif kind==State.Kind.RINSE:
		rinse_machine=fixture.get_node("RinseAppliance")
		rinse_dirty_anchor=to_local(rinse_machine.get_node("DirtyInputAnchor").global_position)
		rinse_clean_anchor=to_local(rinse_machine.get_node("CleanOutputAnchor").global_position)
		item_view.position=rinse_dirty_anchor
	elif fixture.has_node("FoodAnchor"):
		item_view.position=to_local(fixture.get_node("FoodAnchor").global_position)
	if live_display!=null and fixture.has_node("FoodAnchor"):
		var display:=live_display.instantiate() as Node3D
		fixture.get_node("FoodAnchor").add_child(display)
		display.scale=Vector3.ONE*live_display_scale
		item_view.hide()
	status.position=item_view.position+Vector3(0,.65,0)
	title.position=item_view.position+Vector3(0,.85,0)
	if not _preview:
		meter.position.y=item_view.position.y+.47

	# Only the new seafood floor appliances use this reusable display effect.
	if kind in [State.Kind.STEAM,State.Kind.SEAFOOD_GRILL]:
		process_fx = ProcessFX.instantiate() as CPUParticles3D
		process_fx.set("effect_type", 0 if kind == State.Kind.STEAM else 1)
		process_fx.position = item_view.position + Vector3.UP*.055
		add_child(process_fx)

func render_slot(state: State, focus_mask: int, smooth := false) -> void:
	super.render_slot(state, focus_mask, smooth)
	if process_fx == null:return
	var slot := state.slots[station_id]
	# Actual raw-to-cooked phase only. No idle, ready or burnt smoke,
	# and no new authority, timer or protocol fields.
	var processing: bool = not _preview and state.phase == State.Phase.RUNNING and State.COOKED.has(slot.item) and State.APPLIANCE.get(slot.item) == kind
	process_fx.call("set_active",processing)
