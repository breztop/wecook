extends "res://game/local_input.gd"
## One independent kitchen always has logical actor 1. Only the input source
## is assigned to a physical seat. The shared controls and rules are unchanged.
var side := 1
var device := -1
var previous := [false, false, false]
var current := [false, false, false]
var gamepad_axis := Vector2.ZERO

func sample() -> void:
	previous = current.duplicate()
	current = [false, false, false]
	gamepad_axis = Vector2.ZERO
	if device not in Input.get_connected_joypads():
		return
	current = [
		Input.is_joy_button_pressed(device, JOY_BUTTON_A),
		Input.is_joy_button_pressed(device, JOY_BUTTON_B),
		Input.is_joy_button_pressed(device, JOY_BUTTON_X)
	]
	gamepad_axis = Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X), Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
	if gamepad_axis.length() < .18:
		gamepad_axis = Vector2.ZERO

func flush() -> void:
	buffer.clear()
	cancel_throw = true
	sample()
	previous = current.duplicate()

func movement(_actor_id: int, _co_op: bool) -> Vector2:
	return Vector2.ZERO if blocked else (super.movement(side,true)+gamepad_axis).limit_length()

func use_action(_actor_id: int) -> StringName:
	return super.use_action(side)

func use_pressed(_actor_id: int) -> bool:
	return not blocked and (Input.is_action_just_pressed(use_action(1)) or (current[0] and not previous[0]))

func use_held(_actor_id: int) -> bool:
	return not blocked and (Input.is_action_pressed(use_action(1)) or current[0])

func dash_pressed(_actor_id: int) -> bool:
	return not blocked and (super.dash_pressed(side) or (current[1] and not previous[1]))

func throwing(_actor_id: int) -> bool:
	return not blocked and (super.throwing(side) or current[2])

func released_throw(_actor_id: int) -> bool:
	if blocked:
		return false
	if cancel_throw:
		if not throwing(1):
			return false
		cancel_throw = false
	return Input.is_action_just_released(&"throw_food" if side == 1 else &"throw_food_p2") or (previous[2] and not current[2])
