extends Control

const CENTER := Vector2(152, 510)
const KEYS := {&"use_station": Vector2(1160, 550), &"dash": Vector2(1034, 572), &"throw_food": Vector2(1120, 428)}
const INK := Color("273c40ad")
const CREAM := Color("fff7e8")
const MINT := Color("76e4cc")
var movement_only := false
# Modes share the same geometry and renderer; only semantics differ.
var button_layout := KEYS.duplicate()
var buttons := KEYS.duplicate()
var movement_actions: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
var center := CENTER
var fingers := {}
var stick: VirtualJoystick
const State := preload("res://kitchen/rules/kitchen_state.gd")
var controls
var sensitivity := 1
var verb := "Use"
var can_throw := false
var available := false
var cooldown := 0.0
var pulse := {}
var danger := Vector2.ZERO


func update_actions(world, actor: int) -> void:
	var state: State = world.state
	var held := state.held_item(actor)
	var id: StringName = world.focused.get(actor, &"")
	if world.has_method("touch_station"):id=world.touch_station(actor)
	var ground: int = world.flight.nearby(actor)
	var next := "Use"
	var active := ground != 0 or (id != &"" and state.can_use(actor, id))
	if ground:
		next = "Take"
	elif id != &"":
		next = station_verb(state, actor, id)
	var throwable := held in State.RAW or held in State.CHOPPED
	var remaining: float = world.cooks[actor].cooldown / world.cooks[actor].COOLDOWN
	if cooldown > 0 and remaining <= 0:
		pulse[&"dash"] = 1.0
	var alert := Vector2.ZERO
	var soonest := 3.0
	for key in state.slots:
		var slot := state.slots[key]
		# Finished buns can burn while the following camera is across
		# a bridge. Reuse the existing directional alert, not a new timer.
		var hot_bao := slot.kind == State.Kind.STEAM and slot.item in State.BAO_HOT
		if not hot_bao and (slot.kind not in [State.Kind.STOVE, State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER] or (slot.item not in State.DISHES and slot.item not in State.FULL_POTS and slot.item not in State.HOT)):
			continue
		var left := state.heat_time(slot) + state.rules.burn_grace - slot.timer
		if hot_bao and left <= 0.0:continue
		var screen: Vector2 = world.camera.unproject_position(world.stations[key].item_view.global_position)
		if left <= soonest and not Rect2(Vector2(12,106),size-Vector2(24,200)).has_point(screen):
			soonest = left
			alert = screen
	if next != verb or active != available or remaining != cooldown or throwable != can_throw or danger != alert:
		verb = next
		available = active
		cooldown = remaining
		can_throw = throwable
		danger = alert
		queue_redraw()


## Same canonical station label for campaign and restaurant adapters.
static func station_verb(state: State, actor: int, id: StringName) -> String:
	var held := state.held_item(actor)
	var custom:=state.touch_action_label(actor,id)
	if not custom.is_empty():return custom
	match state.slots[id].kind:
		State.Kind.PREP:
			return "Chop" if held == State.Item.EMPTY and state.slots[id].item in State.CHOPPABLE else ("Take" if held == State.Item.EMPTY else "Place")
		State.Kind.STOVE, State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
			return "Plate" if held in State.PLATE_ITEMS else ("Take" if held == State.Item.EMPTY else "Cook")
		State.Kind.SINK: return "Place" if held == State.Item.DIRTY_PLATES else "Wash"
		State.Kind.HATCH: return "Serve"
		State.Kind.TRASH: return "Discard"
		_: return "Take" if held == State.Item.EMPTY else "Place"
	return "Use"

func _process(delta: float) -> void:
	for key in pulse.keys():
		pulse[key] -= delta * 5
		if pulse[key] <= 0:
			pulse.erase(key)
		queue_redraw()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visibility_changed.connect(_reset_controls)
	get_window().focus_exited.connect(_reset_controls)
	get_viewport().size_changed.connect(_reset_controls)
	_reset_controls()


func enable_zoom(world: Node) -> void:
	var button := Button.new()
	button.name = "Zoom"
	button.text = tr("View")
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(112,54)
	add_child(button)
	button.pressed.connect(world.change_zoom.bind(1))
	var place := func():
		var safe := preload("res://ui/screen_layout.gd").safe_rect(self)
		button.position = Vector2(safe.end.x-141,safe.position.y+134)
	resized.connect(place)
	place.call()


func _circle(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.corner_detail = 24
	return style


func _reset_controls() -> void:
	_release_all()
	# Recreate the control to clear its captured finger even when Android skips touch-up.
	if is_instance_valid(stick):
		remove_child(stick)
		stick.queue_free()
		stick = null
	if not is_visible_in_tree():
		return
	var safe := preload("res://ui/screen_layout.gd").safe_rect(self)
	center = Vector2(safe.position.x+CENTER.x,safe.end.y-210)
	buttons.clear()
	for action in button_layout:
		buttons[action] = button_layout[action]+safe.end-Vector2(1280,720)
	queue_redraw()
	stick = VirtualJoystick.new()
	stick.name = "Movement"
	stick.action_left = movement_actions[0]
	stick.action_right = movement_actions[1]
	stick.action_up = movement_actions[2]
	stick.action_down = movement_actions[3]
	stick.joystick_mode = VirtualJoystick.JOYSTICK_FOLLOWING
	stick.size = Vector2(360, 288)
	stick.position = Vector2(center.x - 105, center.y - 182)
	stick.initial_offset_ratio = (center - stick.position) / stick.size
	stick.joystick_size = 176
	stick.tip_size = 70
	stick.deadzone_ratio = [0.13, 0.09, 0.06][sensitivity]
	stick.clampzone_ratio = [0.80, 0.66, 0.54][sensitivity]
	var base := _circle(INK, 88)
	base.set_border_width_all(2)
	base.border_color = Color(CREAM, 0.78)
	for state in ["normal", "pressed"]:
		stick.add_theme_stylebox_override(state + "_joystick", base)
		stick.add_theme_stylebox_override(state + "_tip", _circle(MINT, 35))
	stick.modulate.a = 0.66
	add_child(stick)
	queue_redraw()


func _button_title(action: StringName) -> String:
	match action:
		&"use_station": return tr(verb)
		&"dash": return tr("Dash")
		&"throw_food": return tr("Throw")
	return ""


func _button_ready(action: StringName) -> bool:
	return available if action == &"use_station" else (can_throw if action == &"throw_food" else cooldown <= 0)


func _draw() -> void:
	if movement_only:
		return
	for action in buttons:
		var pos: Vector2 = buttons[action]
		var down := fingers.values().has(action)
		var ready := _button_ready(action)
		var flash: float = pulse.get(action, 0.0)
		var radius := (58.0 if action == &"use_station" else 48.0) * ((0.92 if down else 1.0) + 0.07 * sin(flash * PI))
		draw_circle(pos + Vector2(0, 3), radius + 2, Color(INK, 0.5))
		draw_circle(pos, radius + 2, INK)
		draw_circle(pos, radius, MINT if down or flash > 0 else Color(CREAM, 0.94 if ready else 0.62))
		draw_arc(pos, radius - 3, 0, TAU, 60, Color(CREAM, 0.85) if ready else Color(INK, 0.4), 1.5, true)
		var c := pos + Vector2.UP * 14
		if action == &"dash":
			for x in [-8, 4]:
				draw_polyline([c + Vector2(x, -9), c + Vector2(x + 9, 0), c + Vector2(x, 9)], INK, 4, true)
			if cooldown > 0:
				draw_arc(pos, radius, -PI/2, -PI/2 + TAU * (1 - cooldown), 48, MINT, 6, true)
		elif action == &"throw_food":
			draw_arc(c + Vector2(0, 6), 13, PI, TAU, 20, INK, 3, true)
			draw_circle(c + Vector2(13, 6), 5, INK)
		elif action == &"work":
			draw_line(c + Vector2(-9, 10), c + Vector2(7, -6), INK, 4, true)
			draw_colored_polygon([c + Vector2(2, -10), c + Vector2(9, -17), c + Vector2(17, -9), c + Vector2(10, -2)], INK)
		elif action == &"rotate":
			draw_arc(c, 11, -PI / 2, PI, 28, INK, 3, true)
			draw_colored_polygon([c + Vector2(-14, -2), c + Vector2(-6, -2), c + Vector2(-10, 6)], INK)
		else:
			draw_circle(c, 11, INK, false, 3, true)
			draw_circle(c, 5, INK)
		draw_string(get_theme_default_font(), pos + Vector2(-54, 22), _button_title(action), HORIZONTAL_ALIGNMENT_CENTER, 108, 21, Color("273c40"))
	if danger != Vector2.ZERO:
		var c := danger.clamp(Vector2(74, 145), size-Vector2(74,128))
		if c.y > 350:
			c.x = clampf(c.x, 420, size.x-340)
		var dir := (danger - c).normalized()
		draw_circle(c, 22, Color("#cf3722"))
		draw_colored_polygon([c + dir * 36, c + dir.orthogonal() * 12, c - dir.orthogonal() * 12], Color("#cf3722"))
		draw_string(get_theme_default_font(), c + Vector2(-10, 10), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 30)


func _press_action(action: StringName) -> void:
	if action == &"throw_food" and controls:
		controls.cancel_throw = false
	Input.action_press(action)


func _release_action(action: StringName, cancelled: bool) -> void:
	if cancelled and action == &"throw_food" and controls:
		controls.cancel_throw = true
	Input.action_release(action)


func _release(index: int, cancelled: bool) -> void:
	if not fingers.has(index):
		return
	var action: StringName = fingers[index]
	_release_action(action, cancelled)
	fingers.erase(index)
	pulse[action] = 0.6
	queue_redraw()


func _input(event: InputEvent) -> void:
	if movement_only:
		return
	if not is_visible_in_tree():
		return
	if event is InputEventScreenDrag and fingers.get(event.index) == &"throw_food":
		if event.position.distance_to(buttons[&"throw_food"]) > 92:
			_release(event.index, true)
		return
	if not event is InputEventScreenTouch:
		return
	if not event.pressed or event.canceled:
		_release(event.index, event.canceled)
		return
	for key in buttons:
		if event.position.distance_to(buttons[key]) < (64 if key == &"use_station" else 54):
			if not fingers.values().has(key):
				fingers[event.index] = key
				_press_action(key)
				queue_redraw()
			return


func _release_all() -> void:
	for index in fingers.keys():
		_release(index, true)


func _exit_tree() -> void:
	_release_all()
