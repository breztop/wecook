extends "res://ui/touch_pad.gd"

# The restaurant uses its own action semantics, not a second visual pad.
signal pressed(action: String)
var prep := false
var carrying_furniture := false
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
			if fingers[finger] == &"use_station":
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
		&"throw_food": KEYS[&"throw_food"]
	}
	super._ready()


func _button_title(action: StringName) -> String:
	match action:
		&"rotate": return tr("旋转")
	return super._button_title(action)


func _button_ready(action: StringName) -> bool:
	return super._button_ready(action) if action != &"rotate" else carrying_furniture


func update_context(label: String, ready: bool, moving: bool, throwing := false) -> void:
	if verb == label and available == ready and moving == carrying_furniture and can_throw == throwing: return
	can_throw = throwing
	verb = label
	available = ready
	if moving != carrying_furniture:
		carrying_furniture = moving
		if moving:
			for finger in fingers.keys():
				if fingers[finger] == &"throw_food": _release(finger,true)
			button_layout.erase(&"throw_food")
			buttons.erase(&"throw_food")
			button_layout[&"rotate"] = KEYS[&"throw_food"]
			var safe := preload("res://ui/screen_layout.gd").safe_rect(self)
			buttons[&"rotate"] = button_layout[&"rotate"] + safe.end - Vector2(1280,720)
		else:
			for finger in fingers.keys():
				if fingers[finger] == &"rotate": _release(finger,true)
			button_layout.erase(&"rotate")
			buttons.erase(&"rotate")
			button_layout[&"throw_food"] = KEYS[&"throw_food"]
			buttons[&"throw_food"] = KEYS[&"throw_food"] + preload("res://ui/screen_layout.gd").safe_rect(self).end - Vector2(1280,720)
	queue_redraw()


# Cosmetic cooldown only; the restaurant authority still decides whether to dash.
func set_dash_cooldown(remaining: float) -> void:
	if cooldown > 0 and remaining <= 0:
		pulse[&"dash"] = 1.0
	if cooldown != remaining:
		cooldown = remaining
		queue_redraw()


func _press_action(action: StringName) -> void:
	pressed.emit("use" if action == &"use_station" else ("aim_throw" if action == &"throw_food" else String(action)))
	get_viewport().set_input_as_handled()


func _release_action(action: StringName, cancelled: bool) -> void:
	if action == &"throw_food":
		pressed.emit("cancel_throw" if cancelled else "throw_food")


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
