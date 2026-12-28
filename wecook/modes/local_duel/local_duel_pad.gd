extends "res://ui/touch_pad.gd"
## Reuse the existing touch control visuals. P2 sends the other existing
## InputMap actions, so one finger/joystick can never drive both kitchens.
var seat := 1

func configure(player: int) -> void:
	seat = player
	if seat == 2:
		movement_actions.assign([&"move_left_p2",&"move_right_p2",&"move_forward_p2",&"move_back_p2"])

func _mapped(action: StringName) -> StringName:
	return StringName(str(action)+"_p2") if seat == 2 else action

func _press_action(action: StringName) -> void:
	if action == &"throw_food" and controls:
		controls.cancel_throw = false
	Input.action_press(_mapped(action))

func _release_action(action: StringName, cancelled: bool) -> void:
	if cancelled and action == &"throw_food" and controls:
		controls.cancel_throw = true
	Input.action_release(_mapped(action))
