extends "res://ui/touch_pad.gd"

# The restaurant uses its own action semantics, not a second visual pad.
signal pressed(action: String)
var prep := false
const MOVE_ACTIONS: Array[StringName] = [
	&"restaurant_touch_left", &"restaurant_touch_right",
	&"restaurant_touch_up", &"restaurant_touch_down"
]
var direction: Vector2:
	get:
		return Input.get_vector(MOVE_ACTIONS[0], MOVE_ACTIONS[1], MOVE_ACTIONS[2], MOVE_ACTIONS[3], 0.0)
var work_id: int:
	get:
		for finger in fingers:
			if fingers[finger] == &"work":
				return finger
		return -1


func _ready() -> void:
	movement_actions = MOVE_ACTIONS.duplicate()
	for action in movement_actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	button_layout = {
		&"use_station": KEYS[&"use_station"],
		&"dash": KEYS[&"dash"],
		&"work": KEYS[&"throw_food"]
	}
	if prep:
		button_layout[&"rotate"] = Vector2(KEYS[&"dash"].x - 36, KEYS[&"throw_food"].y)
	super._ready()


func _button_title(action: StringName) -> String:
	match action:
		&"use_station": return tr("拿放")
		&"work": return tr("工作")
		&"rotate": return tr("旋转")
	return super._button_title(action)


func _button_ready(action: StringName) -> bool:
	return action != &"dash" or cooldown <= 0


# Cosmetic cooldown only; the restaurant authority still decides whether to dash.
func set_dash_cooldown(remaining: float) -> void:
	if cooldown > 0 and remaining <= 0:
		pulse[&"dash"] = 1.0
	if cooldown != remaining:
		cooldown = remaining
		queue_redraw()


func _press_action(action: StringName) -> void:
	# Work is a held action sampled by restaurant local_input.gd. Other
	# actions emit once, without activating cooperative global action IDs.
	if action != &"work":
		pressed.emit("use" if action == &"use_station" else String(action))
	get_viewport().set_input_as_handled()


func _release_action(_action: StringName, _cancelled: bool) -> void:
	pass


func _release_movement() -> void:
	for action in MOVE_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)


func _reset_controls() -> void:
	_release_movement()
	super._reset_controls()


func _notification(what: int) -> void:
	if is_inside_tree() and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_reset_controls()


func _exit_tree() -> void:
	_release_movement()
	super._exit_tree()
