extends StaticBody3D

const Target := preload("res://kitchen/world/interaction_target.gd")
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

# Layout-driven stations use the same fixture and renderer as authored
# kitchens, but keep the restaurant's grid collision, meter and label policy.
var movable := false
var movable_yaw := 0.0
var _preview := false
var _progress := 0.0
var meter: MeshInstance3D
var pan: Node3D
var knife: Node3D
var stream: Node3D
var process_fx: CPUParticles3D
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
var item_base_anchor: Vector3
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
	if movable:
		$Visual.rotation.y += movable_yaw
		item_view.position = item_view.position.rotated(Vector3.UP,movable_yaw)
		# The runtime layout owns the two-cell fixtures' occupancy.
		var collision := $Collision as CollisionShape3D
		collision.shape = BoxShape3D.new()
		collision.shape.size = Vector3(1.09,1.12,1.09)
		collision.position.y = .56
	if kind == State.Kind.PIZZA_TRAY:
		mount_tray_visual($Visual if movable else self)
		item_view.position.y = .91
	elif kind == State.Kind.OVEN and pizza_oven:
		oven = Oven.new()
		add_child(oven)
		item_view.oven = true
		item_view.position = Vector3(0,1.01,.355).rotated(Vector3.UP,movable_yaw)
		oven.rotation.y = movable_yaw
		status.position.y = 1.98
		title.position.y = 2.21
	elif kind in APPLIANCES and not (movable and get("floor_fixture") != null):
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
		elif (movable or kind in State.BAO_KINDS or kind in [State.Kind.SOUP, State.Kind.SEAFOOD_GRILL]) and machine.has_node("FoodAnchor"):
			item_view.position = to_local(machine.get_node("FoodAnchor").global_position)
		status.position.y = item_view.position.y + (0.73 if kind == State.Kind.BAO_CRIMP else 0.46)
	_preview = get_viewport().has_meta("kitchen_preview")
	var trim_in_visual := movable and kind in [State.Kind.PLATES, State.Kind.RETURNS, State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER]
	if trim_in_visual:
		$Visual.add_child(trim)
	else:
		add_child(trim)
		trim.rotation.y = movable_yaw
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
	elif not _preview and ((not compact and not movable) or kind in [State.Kind.RANGE,State.Kind.PAN,State.Kind.FRYER]):
		trim.dress(kind)
	if compact and kind not in [State.Kind.HATCH, State.Kind.DRAIN, State.Kind.CRATE, State.Kind.RETURNS] and (not movable or kind in [State.Kind.RANGE,State.Kind.PAN,State.Kind.FRYER]):
		trim.scale = Vector3(0.72,0.92,0.99)
	if _preview:
		add_child(meter)
		meter.hide()
	else:
		add_child(preload("res://kitchen/world/contact_shadow.gd").new(1.65 if movable else (1.49 if compact else 2.35), 1.65 if movable else (1.49 if compact else 1.79),4 if movable else 5.0))
		if not movable:selection.material_override=selection.material_override.duplicate()
		Trim.configure_meter(meter, Vector3(0,item_view.position.y+.42 if movable else 1.47,0.01))
		add_child(meter)
		if movable:
			# Restaurant players use the 2D HUD and grid focus mark.
			set_process(false)
			meter.hide()
			for node in [title,status,selection]:
				node.hide()
				node.queue_free()
	if kind == State.Kind.STOVE:
		pan = $Visual/Pan
	if not movable:
		title.text = station_label
		title.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
		status.font = title.font
	if kind == State.Kind.CRATE:
		# The stock crate is always open. The kit ships with its lid closed.
		Trim.open_crate($Visual)
		if movable:
			item_view.rotation.y = movable_yaw
	elif kind == State.Kind.PREP:
		knife = $Visual.find_child("K_CUTTING_BOARD_knife", true, false)
	item_base_anchor = item_view.position


# Most stations retain their ordinary focus even when an action is rejected.
# A transient catch may opt out of target ranking without changing clearance.
func focus_available(_state: State) -> bool:
	return true


func horizontal_offset(from: Vector3) -> Vector3:
	return Target.box_offset(self,from,reach_size)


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


# The content belongs to the fixture rather than to a particular map or
# controller. Restaurant snapshots supply the same Slot and Rules values.
func render_content(slot: State.Slot,rules: State.Rules,elapsed:float,active:bool,rack_count:=-1,smooth:=false) -> float:
	var duration:=State.FoodRules.processing_duration(slot,rules)
	if oven:
		oven.update_fire(slot.item,elapsed,rules.bake_time+rules.burn_grace-slot.timer)
	item_view.show_slot(slot,rack_count,6 if movable else 2147483647)
	match kind:
		State.Kind.CATCH:
			if movable:
				item_view.position = item_base_anchor+State.catch_offset(slot).rotated(Vector3.UP,movable_yaw)*.28
			if item_view.get_child_count():
				var visual := item_view.get_child(0) as Node3D
				if visual.has_method("set_carried"):visual.call("set_carried",true)
				if not movable:
					var at := State.catch_offset(slot)
					visual.position = visual.position.lerp(at,.32) if smooth else at
		State.Kind.RINSE:
			item_view.position = rinse_clean_anchor if slot.item in State.RINSE_MAP.values() else rinse_dirty_anchor
			if rinse_machine:rinse_machine.call("set_washing",slot.working and State.RINSE_MAP.has(slot.item))
			if item_view.get_child_count() and item_view.get_child(0).has_method("set_carried"):
				item_view.get_child(0).call("set_carried",true)
		State.Kind.SINK:
			if stream:stream.visible=slot.working and slot.timer>0 and slot.stack>0
		State.Kind.PREP:
			knife.rotation.z=preload("res://kitchen/world/service_effects.gd").knife_angle(slot)
		State.Kind.RANGE,State.Kind.PAN,State.Kind.FRYER:
			if trim.burner:
				var hot := slot.item in State.FULL_POTS or slot.item in State.HOT
				var cooking := slot.item in State.BOILING or slot.item in State.FRYING or slot.item in State.CHOPPED
				trim.burner.visible=active and (duration>0 or hot) if movable else (cooking or hot)
	return duration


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
	render_content(slot,state.rules,state.elapsed,not _preview and state.phase == State.Phase.RUNNING,state.rack_count(slot) if kind in [State.Kind.PLATES,State.Kind.DRAIN] else -1,smooth)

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
			if slot.item in State.CHOPPABLE:
				progress = slot.timer / state.rules.chop_time
				text = tr("CHOPPING  %d%%") % floori(slot.timer / state.rules.chop_time * 100)
				color = GOLD
			elif slot.item in State.CHOPPED:
				text = "CHOPPED"
		State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
			var heating := slot.item in State.BOILING or slot.item in State.FRYING or slot.item in State.CHOPPED
			var cooking := heating or slot.item in State.FULL_POTS or slot.item in State.HOT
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
	Trim.paint_meter(meter,progress,color,show_meter,interpolate)
	status.visible = kind >= State.Kind.MIXER or selection.visible or kind in [State.Kind.PREP, State.Kind.STOVE,State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER] or (
			kind in [State.Kind.SINK, State.Kind.RETURNS] and slot.stack > 0)
	if status.text != text:
		status.text = text
	status.modulate = color
