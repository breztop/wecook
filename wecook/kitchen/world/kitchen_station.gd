extends StaticBody3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const MINT := Color("#8ef1d8")
const GOLD := Color("#ffcf82")
const PINK := Color("#ff9d91")
const BLUE := Color("#a7c4ff")

@export_enum("Bell", "Conveyor") var pass_style := 0
@export_enum("Single", "Start", "End") var pass_section := 0
@export var compact := false
@export var station_id: StringName
@export var kind: State.Kind
@export var crate_item: State.Item
@export var station_label: String
@export var reach_size := Vector2(1.65, 1.15)

var _progress := 0.0
var meter := MeshInstance3D.new()
var pan: Node3D
var knife: Node3D
var lid: Node3D
var pedal: Node3D
var stream: Node3D
var _lid_motion: Tween
var _open := false
var trim := preload("res://kitchen/world/station_trim.gd").new()

@onready var item_view: ItemView = $ItemAnchor
@onready var title: Label3D = $Title
@onready var status: Label3D = $Status
@onready var selection: MeshInstance3D = $Selection


func _ready() -> void:
	add_child(trim)
	if kind == State.Kind.HATCH:
		trim.service_counter(pass_style, pass_section)
	elif kind == State.Kind.TRASH:
		lid = $Visual/Fixture/Lid
		pedal = $Visual/Fixture/Pedal
	elif kind == State.Kind.SINK:
		stream = $Visual/Fixture/WaterStream
		stream.hide()
	elif kind == State.Kind.CRATE:
		trim.market(crate_item)
	elif not compact or kind in [State.Kind.RANGE,State.Kind.PAN,State.Kind.FRYER]:
		trim.dress(kind)
	if compact and kind not in [State.Kind.HATCH, State.Kind.DRAIN, State.Kind.CRATE]:
		trim.scale = Vector3(0.72,0.92,0.99)
	add_child(preload("res://kitchen/world/contact_shadow.gd").new(1.49 if compact else 2.35, 1.49 if compact else 1.79, 5.0))
	selection.material_override = selection.material_override.duplicate()
	var bar := BoxMesh.new()
	bar.size = Vector3(1.08, 0.08, 0.07)
	meter.mesh = bar
	meter.position = Vector3(0, 1.47, 0.01)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	meter.material_override = paint
	add_child(meter)
	if kind == State.Kind.STOVE:
		pan = $Visual/Pan
	title.text = station_label
	title.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	status.font = title.font
	if kind == State.Kind.CRATE:
		# The stock crate is always open. The kit ships with its lid closed.
		$Visual.find_child("K_INGREDIENT_CRATE_lid", true, false).hide()
	elif kind == State.Kind.PREP:
		knife = $Visual.find_child("K_CUTTING_BOARD_knife", true, false)


func _set_lid(open: bool) -> void:
	if open == _open:
		return
	_open = open
	if _lid_motion:
		_lid_motion.kill()
	_lid_motion = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	_lid_motion.set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	_lid_motion.tween_property(lid, "rotation:x", -1.18 if open else 0.0, 0.18)
	_lid_motion.tween_property(pedal, "rotation:x", 0.23 if open else 0.0, 0.12)


func horizontal_offset(from: Vector3) -> Vector3:
	var local := to_local(from)
	var half := reach_size * 0.5
	var edge := Vector3(clampf(local.x, -half.x, half.x), local.y, clampf(local.z, -half.y, half.y))
	var offset := to_global(edge) - from
	offset.y = 0
	return offset


func _process(delta: float) -> void:
	var value := move_toward(meter.scale.x, _progress, delta * 1.8)
	meter.scale.x = value
	meter.position.x = 0.54 * (value - 1)
	if value == _progress:
		set_process(false)


func render_slot(state: State, focus_mask: int, smooth := false) -> void:
	selection.visible = focus_mask != 0
	title.visible = selection.visible and not compact
	title.modulate = [Color("#e1e7f9"), MINT, BLUE, GOLD][focus_mask]
	if selection.visible:
		selection.material_override.albedo_color = title.modulate
		selection.material_override.emission = title.modulate
	var slot := state.slots[station_id]
	match kind:
		State.Kind.CRATE:
			item_view.show_stock(crate_item)
		State.Kind.PLATES, State.Kind.DRAIN:
			if slot.item == State.Item.EMPTY:
				item_view.show_item(State.Item.PLATE, state.rack_count(slot))
			else:
				item_view.show_item(slot.item)
		State.Kind.TRASH:
			_set_lid((focus_mask & 1 and state.can_use(1, station_id)) or
					(focus_mask & 2 and state.can_use(2, station_id)))
		State.Kind.SINK:
			stream.visible = slot.working and slot.timer > 0 and state.dirty_plates > 0
			item_view.show_item(State.Item.PLATE, state.dirty_plates, true)
		_:
			item_view.show_item(slot.item)
	var progress := 0.0
	var text := ""
	var color := MINT
	match kind:
		State.Kind.PREP:
			knife.rotation.z = -absf(sin(slot.timer * 13.0)) * 0.52 if slot.working and slot.item in State.CHOPPABLE else 0.0
			if slot.item in State.CHOPPABLE:
				progress = slot.timer / state.rules.chop_time
				text = tr("CHOPPING  %d%%") % floori(slot.timer / state.rules.chop_time * 100)
				color = GOLD
			elif slot.item in State.CHOPPED:
				text = "CHOPPED"
		State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
			var heating := slot.item in State.BOILING or slot.item in State.CHOPPED
			var cooking := heating or slot.item in State.FULL_POTS or slot.item in State.HOT
			trim.burner.visible = cooking
			if heating:
				progress = slot.timer/state.heat_time(slot)
				text = tr("Cooking rice") if slot.item == State.Item.POT_RAW else tr("Cooking")
				color = GOLD
			elif cooking:
				var left := state.heat_time(slot)+state.rules.burn_grace-slot.timer
				text = tr("READY FOR PLATE") if left>3 else tr("BURNS IN %ds")%ceili(left)
				color = MINT if left>3 else PINK
			elif slot.item in State.BURNT:
				text = tr("BURNT")
				color = PINK
		State.Kind.STOVE:
			pan.rotation.z = 0.065 * sin(slot.timer * 8) if slot.item in State.CHOPPED else 0.0
			trim.burner.visible = slot.item in State.CHOPPED or slot.item in State.DISHES
			if slot.item in State.CHOPPED:
				progress = slot.timer / state.heat_time(slot)
				text = tr("ROASTING  %d%%") % floori(slot.timer / state.heat_time(slot) * 100)
				color = GOLD
			elif slot.item in State.DISHES:
				var remaining := state.heat_time(slot) + state.rules.burn_grace - slot.timer
				text = "READY FOR PLATE" if remaining > 3.0 else tr("BURNS IN %ds") % ceili(remaining)
				color = MINT if remaining > 3.0 else PINK
				progress = minf(1.0, remaining / 3.0)
				if remaining < 3 and sin(state.elapsed * 16) > 0:
					color = Color("#ff3838")
			elif slot.item == State.Item.BURNT:
				text = "BURNT"
				color = PINK
		State.Kind.PLATES, State.Kind.DRAIN:
			text = tr("%d CLEAN") % state.rack_count(slot)
			color = MINT if state.rack_count(slot) > 0 else PINK
		State.Kind.SINK:
			text = tr("%d TO WASH") % state.dirty_plates
			if slot.timer > 0.0:
				progress = slot.timer / state.rules.wash_time
				text = tr("WASHING  %d%%") % floori(slot.timer / state.rules.wash_time * 100)
			color = GOLD if state.dirty_plates > 0 else BLUE
	var interpolate := smooth and meter.visible and progress > 0 and absf(progress - _progress) < 0.25
	_progress = progress
	set_process(interpolate)
	meter.visible = progress > 0
	if meter.visible:
		if not interpolate:
			meter.scale.x = progress
			meter.position.x = 0.54 * (progress - 1)
		meter.material_override.albedo_color = color
	status.visible = selection.visible or kind in [State.Kind.PREP, State.Kind.STOVE,State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER] or (
			kind == State.Kind.SINK and state.dirty_plates > 0)
	if status.text != text:
		status.text = text
	status.modulate = color
