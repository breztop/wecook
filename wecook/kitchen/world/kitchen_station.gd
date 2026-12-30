extends StaticBody3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const MINT := Color("#8ef1d8")
const GOLD := Color("#ffcf82")
const PINK := Color("#ff9d91")
const BLUE := Color("#a7c4ff")

@export_enum("Bell", "Conveyor") var pass_style := 0
@export_enum("Single", "Start", "End") var pass_section := 0
## Visual conveyor projection in metres, along the dispatch side (local -Z).
@export_range(0.0, 1.2, 0.01) var pass_outfeed := 0.0
@export var compact := false
@export var pizza_oven := false
@export var custom_crate_trim := false
@export var station_id: StringName
@export var kind: State.Kind
@export var crate_item: State.Item
@export var station_label: String
@export var reach_size := Vector2(1.65, 1.15)

var _preview := false
var _progress := 0.0
var meter: MeshInstance3D
var pan: Node3D
var knife: Node3D
var stream: Node3D
const Trim := preload("res://kitchen/world/station_trim.gd")
var trim: Trim

@onready var item_view: ItemView = $ItemAnchor
@onready var title: Label3D = $Title
@onready var status: Label3D = $Status
@onready var selection: MeshInstance3D = $Selection


var rinse_machine: Node3D
var capture_machine: Node3D
var rinse_dirty_anchor: Vector3
var rinse_clean_anchor: Vector3
const APPLIANCES := {
	State.Kind.BAO_MIX: "res://assets/equipment/appliances/K_STAND_MIXER.glb",
	State.Kind.BAO_PROOF: "res://assets/equipment/bao/proof_slot_visual.tscn",
	State.Kind.BAO_ROLL: "res://assets/equipment/bao/roll_visual.tscn",
	State.Kind.BAO_FORM: "res://assets/equipment/bao/form_visual.tscn",
	State.Kind.BAO_CRIMP: "res://assets/equipment/bao/crimp_visual.tscn",
	State.Kind.SOUP: "res://assets/equipment/seafood/soup_kettle_visual.tscn",
	State.Kind.SEAFOOD_GRILL: "res://assets/equipment/seafood/seafood_grill_visual.tscn",
	State.Kind.CATCH: "res://assets/equipment/seafood/seafood_capture_visual.tscn",
	State.Kind.RINSE: "res://assets/equipment/seafood/wash/seafood_rinse_visual.tscn",
	State.Kind.MIXER: "res://assets/equipment/appliances/K_STAND_MIXER.glb",
	State.Kind.OVEN: "res://assets/equipment/appliances/K_OVEN.glb",
	State.Kind.GRIDDLE: "res://assets/equipment/utensils/K_MULTIPAN.glb",
	State.Kind.STEAM: "res://assets/equipment/containers/K_BAMBOO_BASKET.glb",
}


const Oven := preload("res://kitchen/world/pizza_oven.gd")
var oven: Oven


# The dynamic restaurant mounts the same appliance art on a movable counter.
static func mount_appliance_visual(visual: Node3D, kind: State.Kind) -> Dictionary:
	var machine := load(APPLIANCES[kind]).instantiate() as Node3D
	visual.add_child(machine)
	var bounds := ItemView.model_bounds(machine)
	var factor := 0.98 / bounds.size[bounds.size.max_axis_index()]
	machine.scale *= factor
	machine.position = Vector3.UP * 0.84 - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	return {"machine": machine, "height": 0.86 + factor * bounds.size.y}


static func mount_tray_visual(parent: Node3D) -> void:
	var board := preload("res://kitchen/world/stage_art.gd").new()
	parent.add_child(board)
	board.box(Vector3(0,.86,0),Vector3(.98,.07,.98),"d78940")
	board.ring(Vector3(0,.9,0),.438,.014,"ffdf9c")
	for i in 12:
		board.orb(Vector3(.393*sin(i*2.4),.901,.39*cos(i*2.4)),Vector3(.065,.009,.04),"fff4d6")


func _ready() -> void:
	# Lazy scene children: inherited station scenes may replace the base script
	# before entering the tree. Eager Node.new() allocations become orphaned.
	meter = MeshInstance3D.new()
	trim = Trim.new()
	if kind == State.Kind.PIZZA_TRAY:
		mount_tray_visual(self)
		item_view.position.y = .91
	elif kind == State.Kind.OVEN and pizza_oven:
		oven = Oven.new()
		add_child(oven)
		item_view.oven = true
		item_view.position = Vector3(0,1.01,.355)
		status.position.y = 1.98
		title.position.y = 2.21
	elif kind in APPLIANCES:
		var appliance := mount_appliance_visual($Visual,kind)
		var machine: Node3D = appliance.machine
		if kind == State.Kind.BAO_CRIMP:
			crimp_machine = machine
		item_view.position.y = appliance.height
		if kind == State.Kind.CATCH:
			capture_machine = machine
			item_view.position = to_local(machine.get_node("FoodAnchor").global_position)
		elif kind == State.Kind.RINSE:
			rinse_machine = machine
			rinse_dirty_anchor = to_local(machine.get_node("DirtyInputAnchor").global_position)
			rinse_clean_anchor = to_local(machine.get_node("CleanOutputAnchor").global_position)
			item_view.position = rinse_dirty_anchor
		elif (kind in State.BAO_KINDS or kind in [State.Kind.SOUP, State.Kind.SEAFOOD_GRILL]) and machine.has_node("FoodAnchor"):
			item_view.position = to_local(machine.get_node("FoodAnchor").global_position)
		status.position.y = item_view.position.y + (0.73 if kind == State.Kind.BAO_CRIMP else 0.46)
	_preview = get_viewport().has_meta("kitchen_preview")
	add_child(trim)
	if kind == State.Kind.HATCH:
		trim.service_counter(pass_style, pass_section, pass_outfeed)
	elif kind == State.Kind.PLATES and compact and $Visual/Mat.visible:
		trim.clean_tray()
	elif kind == State.Kind.RETURNS:
		trim.returns_tray()
	elif kind == State.Kind.SINK:
		stream = $Visual/Fixture/WaterStream
		stream.hide()
	elif kind == State.Kind.CRATE:
		if not custom_crate_trim:
			trim.market(crate_item)
	elif not _preview and (not compact or kind in [State.Kind.RANGE,State.Kind.PAN,State.Kind.FRYER]):
		trim.dress(kind)
	if compact and kind not in [State.Kind.HATCH, State.Kind.DRAIN, State.Kind.CRATE, State.Kind.RETURNS]:
		trim.scale = Vector3(0.72,0.92,0.99)
	if _preview:
		add_child(meter)
		meter.hide()
	else:
		add_child(preload("res://kitchen/world/contact_shadow.gd").new(1.49 if compact else 2.35, 1.49 if compact else 1.79, 5.0))
		selection.material_override = selection.material_override.duplicate()
		Trim.configure_meter(meter, Vector3(0, 1.47, 0.01))
		add_child(meter)
	if kind == State.Kind.STOVE:
		pan = $Visual/Pan
	title.text = station_label
	title.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	status.font = title.font
	if kind == State.Kind.CRATE:
		# The stock crate is always open. The kit ships with its lid closed.
		Trim.open_crate($Visual)
	elif kind == State.Kind.PREP:
		knife = $Visual.find_child("K_CUTTING_BOARD_knife", true, false)


# Most stations retain their ordinary focus even when an action is rejected.
# A transient catch may opt out of target ranking without changing clearance.
func focus_available(_state: State) -> bool:
	return true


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


var crimp_machine: Node3D

# A camera/physics frame is not itself a change to a countertop. Only the
# passive cases below are eligible; moving stock, timers, flames and RINSE
# equipment still take the complete visual path whenever active.
const PASSIVE_VISUAL_KINDS := [
	State.Kind.CRATE, State.Kind.HATCH, State.Kind.COUNTER, State.Kind.TRASH,
	State.Kind.PLATES, State.Kind.DRAIN, State.Kind.PIZZA_TRAY,
]
var _cached_visual_kind := -1
var _cached_visual := Vector4i.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_cached_visual_kind = -1


func render_slot(state: State, focus_mask: int, smooth := false) -> void:
	var slot := state.slots[station_id]
	var passive := kind in PASSIVE_VISUAL_KINDS
	# Empty, non-working stations have no timed visual to update. Explicitly
	# exclude equipment that samples an animation/offset on each render.
	var idle := slot.item == State.Item.EMPTY and slot.stack == 0 and slot.timer == 0.0 and not slot.working and oven == null and kind not in [State.Kind.CATCH, State.Kind.RINSE]
	if passive or idle:
		# Plate racks switch between finite and infinite stock on a restart.
		# State snapshots can replace/reset a slot; use its values, not identity.
		var key := Vector4i(slot.item, slot.stack, focus_mask, state.rules.plate_stock if kind == State.Kind.PLATES else 0)
		if _cached_visual_kind == kind and _cached_visual == key:
			return
		_cached_visual_kind = kind
		_cached_visual = key
	else:
		_cached_visual_kind = -1
	selection.visible = focus_mask != 0
	title.visible = selection.visible and not compact
	title.modulate = [Color("#e1e7f9"), MINT, BLUE, GOLD][focus_mask]
	if selection.visible:
		selection.material_override.albedo_color = title.modulate
		selection.material_override.emission = title.modulate
	if oven:
		oven.update_fire(slot.item, state.elapsed, state.rules.bake_time + state.rules.burn_grace - slot.timer)
	match kind:
		State.Kind.CATCH:
			item_view.show_item(slot.item)
			if item_view.get_child_count():
				var visual := item_view.get_child(0) as Node3D
				if visual.has_method("set_carried"): visual.call("set_carried",true)
				var at := State.catch_offset(slot)
				visual.position = visual.position.lerp(at,.32) if smooth else at
		State.Kind.RINSE:
			item_view.position = rinse_clean_anchor if slot.item in State.RINSE_MAP.values() else rinse_dirty_anchor
			if rinse_machine: rinse_machine.call("set_washing",slot.working and State.RINSE_MAP.has(slot.item))
			item_view.show_item(slot.item)
			if item_view.get_child_count() and item_view.get_child(0).has_method("set_carried"):
				item_view.get_child(0).call("set_carried",true)
		State.Kind.CRATE:
			item_view.show_stock(crate_item)
		State.Kind.PLATES, State.Kind.DRAIN:
			var total := state.rack_count(slot) + int(slot.item != State.Item.EMPTY)
			item_view.show_item(State.Item.PLATE if slot.item == State.Item.EMPTY else slot.item, total)
		State.Kind.RETURNS, State.Kind.SINK:
			if stream:
				stream.visible = slot.working and slot.timer > 0 and slot.stack > 0
			item_view.show_item(State.Item.DIRTY_PLATES, slot.stack)
		_:
			item_view.show_item(slot.item, maxi(slot.stack, 1))
	if _preview:
		status.hide()
		return
	var progress := 0.0
	var text := ""
	var color := MINT
	match kind:
		State.Kind.CATCH:
			text = tr("Catch seafood") if slot.item != State.Item.EMPTY else tr("Waiting for seafood")
			color = MINT if slot.item != State.Item.EMPTY else BLUE
		State.Kind.BAO_MIX, State.Kind.BAO_PROOF, State.Kind.BAO_ROLL, State.Kind.BAO_FORM, State.Kind.BAO_CRIMP:
			progress = state.bao_progress(slot)
			if crimp_machine != null:
				var bits := int(slot.timer) if slot.item in State.BAO_RAW else 0
				crimp_machine.call("present_bits",bits)
			text = tr(state.bao_hint(slot)) if slot.item != State.Item.EMPTY or selection.visible else " "
			color = GOLD if progress > 0.0 and progress < 1.0 else MINT
		State.Kind.RINSE:
			if State.RINSE_MAP.has(slot.item):
				progress = slot.timer / State.RINSE_TIME
				text = tr("Hold to rinse") if not slot.working else "%d%%" % int(progress*100)
				color = GOLD
			elif slot.item in State.RINSE_MAP.values():
				text = tr("Take clean seafood")
				color = MINT
		State.Kind.PREP:
			knife.rotation.z = -absf(sin(slot.timer * 13.0)) * 0.52 if slot.working and slot.item in State.CHOPPABLE else 0.0
			if slot.item in State.CHOPPABLE:
				progress = slot.timer / state.rules.chop_time
				text = tr("CHOPPING  %d%%") % floori(slot.timer / state.rules.chop_time * 100)
				color = GOLD
			elif slot.item in State.CHOPPED:
				text = "CHOPPED"
		State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
			var heating := slot.item in State.BOILING or slot.item in State.FRYING or slot.item in State.CHOPPED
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
			text = "∞" if kind == State.Kind.PLATES and state.rules.plate_stock == 0 else tr("%d CLEAN") % state.rack_count(slot)
			color = MINT if state.rack_count(slot) > 0 else PINK
		State.Kind.RETURNS, State.Kind.SINK:
			text = tr("%d TO WASH") % slot.stack
			if slot.timer > 0.0:
				progress = slot.timer / state.rules.wash_time
				text = tr("WASHING  %d%%") % floori(slot.timer / state.rules.wash_time * 100)
			color = GOLD if slot.stack > 0 else BLUE
		State.Kind.MIXER, State.Kind.OVEN, State.Kind.STEAM, State.Kind.GRIDDLE, State.Kind.SOUP, State.Kind.SEAFOOD_GRILL:
			var mixing := kind == State.Kind.MIXER
			if (mixing and slot.item in State.MIX) or slot.item in State.COOKED:
				progress = slot.timer / (state.rules.mix_time if mixing else state.heat_time(slot))
				text = "%d%%" % int(progress * 100)
			elif slot.item in State.MIX.values() or slot.item in State.COOKED.values():
				text = tr("READY FOR PLATE") if not mixing else tr("Mixed")
				color = GOLD
				if not mixing:
					var left := state.heat_time(slot) + state.rules.burn_grace - slot.timer
					if left <= 4:
						text = tr("BURNS IN %ds") % ceili(left)
						color = PINK
			elif slot.item in [State.Item.BURNT, State.Item.BURNT_TRAY, State.Item.BAO_BURNT]:
				text = tr("BURNT")
				color = PINK
	var show_meter := progress > 0 and kind != State.Kind.BAO_CRIMP
	var interpolate := smooth and meter.visible and show_meter and absf(progress - _progress) < 0.25
	_progress = progress
	set_process(interpolate)
	meter.visible = show_meter
	if meter.visible:
		if not interpolate:
			meter.scale.x = progress
			meter.position.x = 0.54 * (progress - 1)
		meter.material_override.albedo_color = color
	status.visible = kind >= State.Kind.MIXER or selection.visible or kind in [State.Kind.PREP, State.Kind.STOVE,State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER] or (
			kind in [State.Kind.SINK, State.Kind.RETURNS] and slot.stack > 0)
	if status.text != text:
		status.text = text
	status.modulate = color
