extends Control

const CENTER := Vector2(152, 510)
const KEYS := {&"use_station": Vector2(1160, 550), &"dash": Vector2(1034, 572), &"throw_food": Vector2(1120, 428)}
const INK := Color("382337a8")
const CREAM := Color("fff3cf")
const MINT := Color("51d9ca")
var buttons := KEYS.duplicate()
var fingers := {}
var stick: VirtualJoystick


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visibility_changed.connect(_reset_controls)
	get_window().focus_exited.connect(_reset_controls)
	get_viewport().size_changed.connect(_reset_controls)
	_reset_controls()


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
	var center := CENTER
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var transform := get_screen_transform().affine_inverse()
		var left := (transform * Vector2(safe.position)).x
		var right := (transform * Vector2(safe.end)).x
		center.x = maxf(CENTER.x, left + 112)
		for action in KEYS:
			buttons[action] = KEYS[action] - Vector2(maxf(0, 1234 - right), 0)
	stick = VirtualJoystick.new()
	stick.name = "Movement"
	stick.action_left = &"move_left"
	stick.action_right = &"move_right"
	stick.action_up = &"move_forward"
	stick.action_down = &"move_back"
	stick.joystick_mode = VirtualJoystick.JOYSTICK_FOLLOWING
	stick.size = Vector2(360, 288)
	stick.position = Vector2(center.x - 105, 328)
	stick.initial_offset_ratio = (center - stick.position) / stick.size
	stick.joystick_size = 176
	stick.tip_size = 70
	stick.deadzone_ratio = 0.12
	stick.clampzone_ratio = 0.72
	var base := _circle(INK, 88)
	base.set_border_width_all(4)
	base.border_color = CREAM
	for state in ["normal", "pressed"]:
		stick.add_theme_stylebox_override(state + "_joystick", base)
		stick.add_theme_stylebox_override(state + "_tip", _circle(MINT, 35))
	stick.modulate.a = 0.66
	add_child(stick)
	queue_redraw()


func _draw() -> void:
	var names := {&"use_station": tr("Use"), &"dash": tr("Dash"), &"throw_food": tr("Throw")}
	for action in buttons:
		var pos: Vector2 = buttons[action]
		var radius := 58 if action == &"use_station" else 48
		draw_circle(pos, radius + 5, INK)
		draw_circle(pos, radius, MINT if fingers.values().has(action) else Color(CREAM, 0.72))
		draw_string(get_theme_default_font(), pos + Vector2(-54, 8), names[action], HORIZONTAL_ALIGNMENT_CENTER, 108, 24, INK)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventScreenTouch:
		return
	if not event.pressed or event.canceled:
		if fingers.has(event.index):
			Input.action_release(fingers[event.index])
			fingers.erase(event.index)
			queue_redraw()
		return
	for key in buttons:
		if event.position.distance_to(buttons[key]) < (64 if key == &"use_station" else 54):
			if not fingers.values().has(key):
				fingers[event.index] = key
				Input.action_press(key)
				queue_redraw()
			return


func _release_all() -> void:
	for action in fingers.values():
		Input.action_release(action)
	fingers.clear()


func _exit_tree() -> void:
	_release_all()
