extends "res://kitchen/world/kitchen_station.gd"
## An actual CATCH slot represented by the shared live seafood models.
var submerged := false
var warning_label: Label3D
func _ready() -> void:
	super._ready()
	capture_machine = null
	for child in $Visual.get_children():
		child.free()
	collision_layer = 0
	collision_mask = 0
	item_view.position = Vector3(0,.04,0)
	item_view.scale = Vector3.ONE*1.35
	title.position = Vector3(0,.58,0)
	status.position = Vector3(0,.92,0)
	warning_label=status.duplicate() as Label3D
	warning_label.name="TideWarning"
	warning_label.font=preload("res://assets/ui/moon_dock_theme.tres").get_font("font","Display")
	warning_label.pixel_size=.012
	warning_label.position.y=1.28
	warning_label.font_size=34
	warning_label.modulate=Color("ffcf75")
	warning_label.hide()
	add_child(warning_label)
	selection.position = Vector3(0,.018,0)
	meter.position = Vector3(0,.9,0)
	trim.hide()
	for child in get_children():
		if child != item_view and child != title and child != status and child != selection and child != meter and child != trim and child is MeshInstance3D:
			child.hide()
func set_submerged(value: bool) -> void:
	if submerged == value:
		return
	submerged = value
	visible = not value
# Read the live authoritative/snapshot slot during target selection, not a
# cached last-rendered model. A depleted beach pickup has no animal to select.
# Keep horizontal_offset unchanged for physical clearance and food flight.
func focus_available(state: State) -> bool:
	var slot: State.Slot = state.slots.get(station_id)
	return not submerged and slot != null and slot.item != State.Item.EMPTY

func horizontal_offset(from: Vector3) -> Vector3:
	return Vector3(999,0,999) if submerged else super.horizontal_offset(from)
func render_slot(state: State,focus_mask: int,smooth := false) -> void:
	super.render_slot(state,focus_mask,smooth)
	var available := state.slots[station_id].item != State.Item.EMPTY
	var tide = get_node("../../Motion")
	# The shared wander radius is scaled with the live model. Close to
	# the wet edge this can otherwise push an exposed animal into water.
	# Keep only its visual offset on the dry side; the authoritative
	# catch site and wet-time refill window remain unchanged.
	if available and not submerged and item_view.get_child_count() and tide.has_method("shoreline_x"):
		var animal := item_view.get_child(0) as Node3D
		var at := animal.global_position
		at.x = minf(at.x,tide.shoreline_x(at.z,tide.clock)-.25)
		animal.position=item_view.to_local(at)
	# Beach targets have no tabletop to fill. A thin player-colored ring
	# follows the animal, while the empty site has no marker.
	selection.visible = focus_mask != 0 and available and not submerged
	if selection.visible:
		var colors := [Color("#708983"),Color("#36AE91"),Color("#467DC8"),Color("#C49337")]
		selection.material_override.albedo_color = Color(colors[focus_mask],.86)
		var offset := Vector3.ZERO
		if item_view.get_child_count():
			offset = item_view.get_child(0).position * item_view.scale
		selection.position = Vector3(offset.x,.018,offset.z)
	status.visible = status.visible and focus_mask != 0 and not submerged
	var warns:=false
	if focus_mask != 0 and available and not submerged and tide.has_method("seconds_until_close"):
		var remaining:float=tide.seconds_until_close(position,tide.clock)
		if remaining <= 3.0:
			var text:=tr("Water in %ds") % ceili(remaining)
			if warning_label.text!=text:warning_label.text=text
			status.hide()
			warns=true
	warning_label.visible=warns
	visible = not submerged
