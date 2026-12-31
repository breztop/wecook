extends "res://game/local_input.gd"
const NAMES = ["向左", "向右", "向上", "向下", "交互", "投掷 / 旋转", "交互（备用）", "冲刺"]
const ACTIONS = ["", "", "", "", "use", "aim_throw", "use", "dash"]
var keys = [
	[KEYS[&"move_left"][0], KEYS[&"move_right"][0], KEYS[&"move_forward"][0], KEYS[&"move_back"][0], KEYS[&"use_station"][0], KEYS[&"throw_food"][0], KEYS[&"use_station"][1], KEYS[&"dash"][0]],
	[KEYS[&"move_left_p2"][0], KEYS[&"move_right_p2"][0], KEYS[&"move_forward_p2"][0], KEYS[&"move_back_p2"][0], KEYS[&"use_station_p2"][0], KEYS[&"throw_food_p2"][0], KEYS[&"use_station_p2"][1], KEYS[&"dash_p2"][0]]
]
var count = 1
var touch


func pad(p):
	var pads = Input.get_connected_joypads()
	var idx = p if pads.size() >= count else p - (count - pads.size())
	return pads[idx] if idx >= 0 and idx < pads.size() else -1


func direction(p):
	if blocked: return Vector2.ZERO
	var move = Vector2.ZERO
	if p < 2:
		var k = keys[p]
		move = Vector2(
			int(Input.is_key_pressed(k[1])) - int(Input.is_key_pressed(k[0])),
			int(Input.is_key_pressed(k[3])) - int(Input.is_key_pressed(k[2]))
		)
	var id = pad(p)
	if id >= 0:
		var stick = Vector2(
			Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
		)
		if stick.length() > .2:
			move += stick
	if p == 0 and is_instance_valid(touch):
		move += touch.direction
	return move.limit_length()


func work(p):
	if blocked: return false
	if p == 0 and is_instance_valid(touch) and touch.work_id >= 0:
		return true
	var id = pad(p)
	return (
		(p < 2 and (Input.is_key_pressed(keys[p][4]) or Input.is_key_pressed(keys[p][6])))
		or (id >= 0 and Input.is_joy_button_pressed(id, JOY_BUTTON_A))
	)


func action(event):
	if event is InputEventJoypadButton:
		for p in count:
			if pad(p) == event.device and (event.pressed or event.button_index == JOY_BUTTON_Y):
				return [
					p,
					(
						{
							JOY_BUTTON_A: "use",
							JOY_BUTTON_Y: "aim_throw" if event.pressed else "throw_food",
							JOY_BUTTON_B: "dash",
							JOY_BUTTON_START: "advance"
						}
						. get(event.button_index, "")
					)
				]
	if event is InputEventKey and not event.echo:
		for p in mini(count, 2):
			if (
				event.keycode == KEY_SHIFT
				and count > 1
				and (p == 1) != (event.location == KEY_LOCATION_RIGHT)
			):
				continue
			var idx = keys[p].find(event.keycode)
			if idx >= 0:
				return [p, ACTIONS[idx] if event.pressed else ("throw_food" if idx == 5 else "")]
	return [0, ""]
