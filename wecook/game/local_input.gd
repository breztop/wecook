extends RefCounted

var blocked := false
var cancel_throw := false
var buffer := {}

# Every mode discards buffered presses and aiming on a screen/round
# transition. Specialised pads flush their latch history through the same path.
func reset_context(value: bool, pad = null, release := Callable()) -> void:
	if value and release.is_valid(): release.call()
	blocked = value
	buffer.clear()
	cancel_throw = true
	if has_method("flush"): call("flush")
	if value and is_instance_valid(pad): pad._reset_controls()


# Keep a tap during a dash and for up to six physics frames afterwards.
func consume_use(actor: int, available: bool, delta: float, dash_left := 0.0) -> bool:
	return consume_buffered_use(actor, use_pressed(actor), available, delta, dash_left)


func consume_buffered_use(actor: int, pressed: bool, available: bool, delta: float, dash_left: float) -> bool:
	if pressed:
		buffer[actor] = 0.1 + dash_left
	if not buffer.has(actor):
		return false
	buffer[actor] -= delta
	if dash_left > 0:
		return false
	if available or buffer[actor] <= 0.0001:
		buffer.erase(actor)
		return true
	return false


const KEYS := {
	&"move_left": [KEY_A],
	&"move_right": [KEY_D],
	&"move_forward": [KEY_W],
	&"move_back": [KEY_S],
	&"use_station": [KEY_E, KEY_SPACE],
	&"move_left_p2": [KEY_LEFT],
	&"move_right_p2": [KEY_RIGHT],
	&"move_forward_p2": [KEY_UP],
	&"move_back_p2": [KEY_DOWN],
	&"use_station_p2": [KEY_SLASH, KEY_KP_0],
	&"dash": [KEY_SHIFT],
	&"dash_p2": [KEY_SHIFT],
	&"throw_food": [KEY_Q],
	&"throw_food_p2": [KEY_PERIOD, KEY_KP_1],
	&"practice_shift": [KEY_T],
	&"start_shift": [KEY_ENTER, KEY_KP_ENTER],
	&"restart_shift": [KEY_R],
	&"pause_shift": [KEY_ESCAPE],
}


func install_actions() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if key == KEY_SHIFT:
				event.location = KEY_LOCATION_LEFT if action == &"dash" else KEY_LOCATION_RIGHT
			InputMap.action_add_event(action, event)


func movement(actor_id: int, co_op: bool) -> Vector2:
	if blocked:
		return Vector2.ZERO
	var arrows := Input.get_vector(&"move_left_p2", &"move_right_p2", &"move_forward_p2", &"move_back_p2", 0.0)
	if actor_id == 2:
		return arrows
	var wasd := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back", 0.0)
	return wasd if co_op else (wasd + arrows).limit_length()


func use_action(actor_id: int) -> StringName:
	return &"use_station_p2" if actor_id == 2 else &"use_station"


func use_pressed(actor_id: int) -> bool:
	if blocked:
		return false
	return Input.is_action_just_pressed(use_action(actor_id))


func use_held(actor_id: int) -> bool:
	if blocked:
		return false
	return Input.is_action_pressed(use_action(actor_id))


func dash_pressed(actor: int) -> bool:
	if blocked:
		return false
	return Input.is_action_just_pressed(&"dash" if actor == 1 else &"dash_p2")


func throwing(actor: int) -> bool:
	if blocked:
		return false
	return Input.is_action_pressed(&"throw_food" if actor == 1 else &"throw_food_p2")


func released_throw(actor: int) -> bool:
	if blocked:
		return false
	if actor == 1 and cancel_throw:
		if not Input.is_action_pressed(&"throw_food"):
			return false
		cancel_throw = false
	return Input.is_action_just_released(&"throw_food" if actor == 1 else &"throw_food_p2")
