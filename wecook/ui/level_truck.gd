extends Node2D

## The little delivery truck the player drives around the shift map.
## Drawn top-down in local space, so the node itself only needs a rotation.

const BODY := Color(0.937255, 0.717647, 0.203922, 1)
const CARGO := Color(1, 0.964706, 0.858824, 1)
const TRIM := Color(0.380392, 0.239216, 0.113725, 1)
const GLASS := Color(0.164706, 0.231373, 0.298039, 1)
const TIRE := Color(0.101961, 0.109804, 0.133333, 1)
const HUB := Color(0.827451, 0.843137, 0.870588, 1)
const PAN := Color(0.639216, 0.678431, 0.737255, 1)
const LAMP := Color(1, 0.945098, 0.682353, 1)

var velocity := Vector2.ZERO
var facing := 0.0
var wheel := 0.0


func _draw() -> void:
	draw_set_transform(Vector2(3.5, 15.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 41.0, Color(0.0, 0.0, 0.0, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for x in [-20.0, 19.0]:
		for y in [-19.0, 19.0]:
			draw_circle(Vector2(x, y), 8.5, TIRE)
			draw_circle(Vector2(x, y), 4.5, HUB)
			var spoke := Vector2(cos(wheel), sin(wheel)) * 3.6
			draw_line(Vector2(x, y) - spoke, Vector2(x, y) + spoke, TIRE, 1.7, true)

	_round(Rect2(-37.0, -21.0, 74.0, 42.0), 13.0, TRIM.darkened(0.42))
	_round(Rect2(-33.0, -17.0, 66.0, 34.0), 10.0, BODY)
	_round(Rect2(-32.0, -16.0, 64.0, 12.0), 8.0, BODY.lightened(0.22))
	_round(Rect2(-29.0, -13.0, 31.0, 26.0), 6.0, CARGO)
	_round(Rect2(12.0, -13.0, 13.0, 26.0), 4.5, GLASS)

	draw_circle(Vector2(-12.0, 0.0), 11.0, PAN)
	draw_circle(Vector2(-12.0, 0.0), 8.3, PAN.lightened(0.16))
	draw_arc(Vector2(-12.0, 0.0), 8.3, 0.0, TAU, 18, PAN.darkened(0.22), 1.5, true)
	draw_line(Vector2(-23.0, 0.0), Vector2(-29.0, 0.0), PAN.darkened(0.12), 2.8, true)

	draw_rect(Rect2(30.0, -13.0, 3.0, 26.0), TRIM.darkened(0.3), true)
	draw_circle(Vector2(34.0, -10.0), 3.6, LAMP)
	draw_circle(Vector2(34.0, 10.0), 3.6, LAMP)


func _round(rect: Rect2, radius: float, color: Color) -> void:
	draw_rect(Rect2(rect.position + Vector2(radius, 0.0), rect.size - Vector2(radius * 2.0, 0.0)), color, true)
	draw_rect(Rect2(rect.position + Vector2(0.0, radius), rect.size - Vector2(0.0, radius * 2.0)), color, true)
	for corner in [
		rect.position + Vector2(radius, radius),
		rect.position + Vector2(rect.size.x - radius, radius),
		rect.position + Vector2(radius, rect.size.y - radius),
		rect.position + Vector2(rect.size.x - radius, rect.size.y - radius),
	]:
		draw_circle(corner, radius, color)
