extends StaticBody3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")
const Cook := preload("res://actors/kitchen_player.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const MINT := Color("#8ef1d8")
const GOLD := Color("#ffcf82")
const PINK := Color("#ff9d91")
const BLUE := Color("#a7c4ff")

@export var station_id: StringName
@export var kind: State.Kind
## Ingredient id a crate hands out. Ignored by every other station kind.
@export var crate_ingredient: StringName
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
	var color_count := 0
	var focus_color := Color("#e1e7f9")
	for seat in Cook.COLORS.size():
		if focus_mask & (1 << seat):
			focus_color = Cook.COLORS[seat]
			color_count += 1
	title.modulate = GOLD if color_count > 1 else focus_color
	var slot := state.slots[station_id]
	var shown := slot.item
	if kind == State.Kind.CRATE:
		shown = slot.stock
	elif kind == State.Kind.PLATES:
		shown = State.PLATE if state.clean_plates > 0 else State.EMPTY
	item_view.show_item(shown)
	var text := ""
	var color := MINT
	match kind:
		State.Kind.PREP:
			if State.is_single(slot.item):
				if State.single_form(slot.item) == Ingredient.RAW:
					text = "CHOPPING  %d%%" % floori(slot.timer / state.rules.chop_time * 100)
					color = GOLD
				else:
					text = "CHOPPED"
		State.Kind.STOVE:
			if State.is_single(slot.item):
				var form := State.single_form(slot.item)
				var ingredient := state.ingredient(slot.item)
				if form == Ingredient.BURNT:
					text = "BURNT"
					color = PINK
				elif form == Ingredient.COOKED:
					var remaining := state.rules.cook_time + state.rules.burn_grace - slot.timer
					text = "READY FOR PLATE" if remaining > 3.0 else "BURNS IN %ds" % ceili(remaining)
					color = MINT if remaining > 3.0 else PINK
				else:
					text = "%s  %d%%" % [
						(ingredient.cook_verb if ingredient != null else "COOKING").to_upper() + "ING",
						floori(slot.timer / state.rules.cook_time * 100),
					]
					color = GOLD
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
