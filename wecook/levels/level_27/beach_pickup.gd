extends "res://kitchen/world/kitchen_station.gd"
## An actual CATCH slot represented by the shared live seafood models.
var submerged := false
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
	selection.position = Vector3(0,.01,0)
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
func horizontal_offset(from: Vector3) -> Vector3:
	return Vector3(999,0,999) if submerged else super.horizontal_offset(from)
func render_slot(state: State,focus_mask: int,smooth := false) -> void:
	super.render_slot(state,focus_mask,smooth)
	status.visible = status.visible and focus_mask != 0
	visible = not submerged
