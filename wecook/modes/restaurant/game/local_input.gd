extends RefCounted
const NAMES = ["向左", "向右", "向上", "向下", "拿取", "旋转", "工作", "冲刺"]
const ACTIONS = ["", "", "", "", "use", "rotate", "", "dash"]
var keys = [
	[KEY_A, KEY_D, KEY_W, KEY_S, KEY_E, KEY_Q, KEY_SPACE, KEY_SHIFT],
	[KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SLASH, KEY_PERIOD, KEY_KP_0, KEY_SHIFT]
]
var count = 1
var touch


func pad(p):
	var pads = Input.get_connected_joypads()
	var idx = p if pads.size() >= count else p - (count - pads.size())
	return pads[idx] if idx >= 0 and idx < pads.size() else -1


func direction(p):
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
	if p == 0 and is_instance_valid(touch) and touch.work_id >= 0:
		return true
	var id = pad(p)
	return (
		(p < 2 and Input.is_key_pressed(keys[p][6]))
		or (id >= 0 and Input.is_joy_button_pressed(id, JOY_BUTTON_X))
	)


func action(event):
	if event is InputEventJoypadButton and event.pressed:
		for p in count:
			if pad(p) == event.device:
				return [
					p,
					(
						{
							JOY_BUTTON_A: "use",
							JOY_BUTTON_Y: "rotate",
							JOY_BUTTON_B: "dash",
							JOY_BUTTON_START: "advance"
						}
						. get(event.button_index, "")
					)
				]
	if event is InputEventKey and event.pressed and not event.echo:
		for p in mini(count, 2):
			if (
				event.keycode == KEY_SHIFT
				and count > 1
				and (p == 1) != (event.location == KEY_LOCATION_RIGHT)
			):
				continue
			var idx = keys[p].find(event.keycode)
			if idx >= 0:
				return [p, ACTIONS[idx]]
	return [0, ""]
