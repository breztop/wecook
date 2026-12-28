extends Control
signal pressed(action: String)
var stick_id = -1
var work_id = -1
var direction = Vector2.ZERO
var prep = false
var font
var center = Vector2.ZERO
var buttons = {}
const INK := Color("273c40ad")
const CREAM := Color("fff7e8")
const MINT := Color("76e4cc")
const GOLD := Color("ffd278")
var titles = {"use": "拿放", "work": "工作", "dash": "冲刺", "rotate": "旋转"}


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(arrange)
	arrange()


func arrange():
	center = Vector2(108, size.y - 106)
	buttons = {
		"use": size - Vector2(82, 114),
		"work": size - Vector2(181, 89),
		"dash": size - Vector2(84, 205)
	}
	if prep:
		buttons["rotate"] = size - Vector2(181, 183)
	queue_redraw()


func _draw():
	draw_circle(center + Vector2(0, 3), 79, Color(INK, .5))
	draw_circle(center, 79, INK)
	draw_circle(center, 76, Color(INK, .74))
	draw_arc(center, 76, 0, TAU, 64, Color(CREAM, .78), 2, true)
	draw_circle(center + direction * 43, 31, MINT)
	for key in buttons:
		var pos = buttons[key]
		draw_circle(pos + Vector2(0, 3), 44, Color(INK, .5))
		draw_circle(pos, 44, INK)
		var fill := GOLD if key == "use" else CREAM
		if key == "work" and work_id >= 0:
			fill = MINT
		draw_circle(pos, 40, fill)
		draw_arc(pos, 37, 0, TAU, 60, Color(CREAM, .85), 1.5, true)
		draw_string(
			font,
			pos + Vector2(-40, 7),
			tr(titles[key]),
			HORIZONTAL_ALIGNMENT_CENTER,
			80,
			20,
			Color("273c40")
		)


func _input(event):
	if not visible or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var at = event.position
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == stick_id:
				direction = Vector2.ZERO
				stick_id = -1
				queue_redraw()
			if event.index == work_id:
				work_id = -1
				queue_redraw()
			return
		if center.distance_to(at) < 95:
			stick_id = event.index
		for key in buttons:
			if buttons[key].distance_to(at) < 45:
				if key == "work":
					work_id = event.index
					queue_redraw()
				else:
					pressed.emit(key)
				get_viewport().set_input_as_handled()
				return
	if event.index == stick_id:
		direction = ((at - center) / 54).limit_length()
		queue_redraw()
		get_viewport().set_input_as_handled()
