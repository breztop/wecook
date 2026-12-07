extends StaticBody3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const MINT := Color("#8ef1d8")
const GOLD := Color("#ffcf82")
const PINK := Color("#ff9d91")
const BLUE := Color("#a7c4ff")

@export var station_id: StringName
@export var kind: State.Kind
@export var crate_item: State.Item
@export var station_label: String
@export var reach_size := Vector2(1.65, 1.15)

@onready var item_view: ItemView = $ItemAnchor
@onready var title: Label3D = $Title
@onready var status: Label3D = $Status
@onready var selection: MeshInstance3D = $Selection


func _ready() -> void:
	title.text = station_label


func horizontal_offset(from: Vector3) -> Vector3:
	var local := to_local(from)
	var half := reach_size * 0.5
	var edge := Vector3(clampf(local.x, -half.x, half.x), local.y, clampf(local.z, -half.y, half.y))
	var offset := to_global(edge) - from
	offset.y = 0
	return offset


func render_slot(state: State, focus_mask: int) -> void:
	selection.visible = focus_mask != 0
	title.modulate = [Color("#e1e7f9"), MINT, BLUE, GOLD][focus_mask]
	var slot := state.slots[station_id]
	var shown := slot.item
	if kind == State.Kind.CRATE:
		shown = crate_item
	elif kind == State.Kind.PLATES:
		shown = State.Item.PLATE if state.clean_plates > 0 else State.Item.EMPTY
	item_view.show_item(shown)
	var text := ""
	var color := MINT
	match kind:
		State.Kind.PREP:
			if slot.item in State.RAW:
				text = "CHOPPING  %d%%" % floori(slot.timer / state.rules.chop_time * 100)
				color = GOLD
			elif slot.item in State.CHOPPED:
				text = "CHOPPED"
		State.Kind.STOVE:
			if slot.item in State.CHOPPED:
				text = "ROASTING  %d%%" % floori(slot.timer / state.rules.cook_time * 100)
				color = GOLD
			elif slot.item in State.DISHES:
				var remaining := state.rules.cook_time + state.rules.burn_grace - slot.timer
				text = "READY FOR PLATE" if remaining > 3.0 else "BURNS IN %ds" % ceili(remaining)
				color = MINT if remaining > 3.0 else PINK
			elif slot.item == State.Item.BURNT:
				text = "BURNT"
				color = PINK
		State.Kind.PLATES:
			text = "%d CLEAN" % state.clean_plates
			color = MINT if state.clean_plates > 0 else PINK
		State.Kind.SINK:
			text = "%d TO WASH" % state.dirty_plates
			if slot.timer > 0.0:
				text = "WASHING  %d%%" % floori(slot.timer / state.rules.wash_time * 100)
			color = GOLD if state.dirty_plates > 0 else BLUE
	if status.text != text:
		status.text = text
	status.modulate = color
