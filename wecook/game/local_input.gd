extends RefCounted

const CookInput := preload("res://game/cook_input.gd")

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
			InputMap.action_add_event(action, event)


func movement(actor_id: int, co_op: bool) -> Vector2:
	var arrows := Input.get_vector(&"move_left_p2", &"move_right_p2", &"move_forward_p2", &"move_back_p2")
	if actor_id == 2:
		return arrows
	var wasd := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return wasd if co_op else (wasd + arrows).limit_length()


func use_action(actor_id: int) -> StringName:
	return &"use_station_p2" if actor_id == 2 else &"use_station"


func sample(actor_id: int, co_op: bool) -> CookInput:
	var action := use_action(actor_id)
	return CookInput.new(movement(actor_id, co_op), Input.is_action_just_pressed(action), Input.is_action_pressed(action))
