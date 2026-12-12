extends Node2D

## One island stop on the shift map. Draws its own coin, flag and title in world
## space so the truck can drive past it without any UI layout involved.

const READY := Color(0.376471, 0.803922, 0.454902, 1)
const CLEARED := Color(1, 0.815686, 0.262745, 1)
const LOCKED := Color(0.494118, 0.505882, 0.501961, 1)
const GOLD := Color(0.980392, 0.796078, 0.301961, 1)
const GOLD_DEEP := Color(0.800000, 0.541176, 0.152941, 1)
const GOLD_HI := Color(1, 0.925490, 0.631373, 1)
const POLE := Color(0.352941, 0.239216, 0.145098, 1)
const PLATE := Color(0.980392, 0.976471, 0.949020, 1)

var level_id: StringName
var available := false
var cleared := false
var highlighted := false
## Index into the page's card list, so duplicate IDs still resolve to their own card.
var order := 0

var _pulse := 0.0
var _title := ""
var _caption: Label


func setup(id: StringName, title: String, index: int, usable: bool, done: bool) -> void:
	level_id = id
	order = index
	available = usable
	cleared = done
	if _caption == null:
		_caption = Label.new()
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption.position = Vector2(-170.0, -132.0)
		_caption.size = Vector2(340.0, 30.0)
		_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_caption.add_theme_font_size_override("font_size", 17)
		_caption.add_theme_color_override("font_outline_color", Color(0.043, 0.098, 0.145, 0.92))
		_caption.add_theme_constant_override("outline_size", 8)
		add_child(_caption)
	_title = title
	_refresh_caption()
	queue_redraw()


func set_highlight(on: bool) -> void:
	if highlighted == on:
		return
	highlighted = on
	_pulse = 0.0
	_refresh_caption()
	queue_redraw()


## Only the marker the truck is parked at spells out its name; the rest keep a
## number so the map stays readable from a distance.
func _refresh_caption() -> void:
	if _caption == null:
		return
	_caption.text = "%02d  ·  %s" % [order + 1, _title] if highlighted else "%02d" % (order + 1)
	_caption.add_theme_color_override("font_color", Color(1, 1, 1, 1) if available else Color(0.85, 0.87, 0.88, 1))


func _process(delta: float) -> void:
	if not highlighted:
		return
	_pulse += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 10.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 38.0, Color(0.0, 0.0, 0.0, 0.24))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_draw_flag()

	draw_circle(Vector2.ZERO, 33.0, GOLD_DEEP)
	draw_circle(Vector2.ZERO, 29.0, GOLD)
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 52, GOLD_HI, 3.0, true)

	if available:
		_draw_plate()
	else:
		_draw_lock()

	if highlighted:
		var beat := 0.5 + 0.5 * sin(_pulse * 5.2)
		draw_arc(Vector2.ZERO, 39.0 + beat * 7.0, 0.0, TAU, 60, Color(1, 1, 1, 0.35 + beat * 0.45), 4.0, true)


func _draw_flag() -> void:
	var base := Vector2(12.0, -10.0)
	var top := Vector2(12.0, -84.0)
	draw_line(base, top, POLE, 5.5, true)
	draw_circle(top + Vector2(0.0, -3.0), 5.0, GOLD_HI)
	var tint := _tint()
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(2.0, -3.0),
		top + Vector2(52.0, 9.0),
		top + Vector2(2.0, 21.0),
	]), tint)
	draw_line(top + Vector2(2.0, -3.0), top + Vector2(52.0, 9.0), tint.darkened(0.28), 2.5, true)
	draw_line(top + Vector2(52.0, 9.0), top + Vector2(2.0, 21.0), tint.darkened(0.28), 2.5, true)
	draw_line(top + Vector2(2.0, 9.0), top + Vector2(2.0, 21.0), tint.darkened(0.28), 2.5, true)


func _draw_plate() -> void:
	draw_circle(Vector2.ZERO, 17.0, Color(0.839216, 0.858824, 0.874510, 1))
	draw_circle(Vector2.ZERO, 13.0, PLATE)
	draw_arc(Vector2.ZERO, 8.0, PI, TAU, 20, Color(0.376471, 0.803922, 0.454902, 1) if not cleared else GOLD_DEEP, 2.6, true)


func _draw_lock() -> void:
	draw_circle(Vector2.ZERO, 8.0, Color(0.611765, 0.627451, 0.615686, 1))
	draw_rect(Rect2(Vector2(-8.0, -1.0), Vector2(16.0, 12.0)), Color(0.611765, 0.627451, 0.615686, 1), true)
	draw_arc(Vector2(0.0, -3.0), 6.0, PI, TAU, 18, Color(0.611765, 0.627451, 0.615686, 1), 3.0, true)


func _tint() -> Color:
	if cleared:
		return CLEARED
	return READY if available else LOCKED
