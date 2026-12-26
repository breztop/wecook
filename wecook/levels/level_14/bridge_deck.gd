extends "res://levels/shared/chapter_deck.gd"

# Authored bridge span may be a fractional tile. Only this level uses the
# expanded open footprint; both support and art retain the same room clock.
@export var span_x := 0.0
@export var bridge_width := 1.30
@export var open_seconds := 7.2

func is_open_at(seconds: float) -> bool:
	return fposmod(seconds + delay, period) < open_seconds

func _ready() -> void:
	super._ready()
	if span_x > 0.0:
		extent.x = span_x * 0.5
	extent.y = bridge_width * 0.5
	var shape: BoxShape3D = $Floor.get_child(0).shape
	shape.size = Vector3(extent.x * 2.0, shape.size.y, bridge_width)
	var plank := extent.x * 2.0 / tiles.x
	var rim := extent.y - 0.065
	for child in art.get_children():
		child.free()
	art.box(Vector3(0, -0.23, 0), Vector3(extent.x * 2, 0.32, bridge_width), "30283e")
	for i in tiles.x:
		var x := (i + 0.5) * plank - extent.x
		art.box(Vector3(x, -0.075, 0), Vector3(plank - 0.075, 0.14, bridge_width - 0.11), "94754e" if i % 2 else "b09162")
		for j in range(-1, 2):
			art.box(Vector3(x + j * plank * 0.26, 0.003, 0), Vector3(0.027, 0.016, bridge_width - 0.19), "635044")
		for side in [-1, 1]:
			art.box(Vector3(x, 0.015, side * rim), Vector3(plank - 0.06, 0.09, 0.12), "4e3f45")
			art.box(Vector3(x, 0.065, side * rim), Vector3(plank - 0.14, 0.035, 0.055), "cba461")
			for bolt in [-1, 1]:
				art.orb(Vector3(x + bolt * plank * 0.33, 0.07, side * rim), Vector3(0.10, 0.065, 0.10), "f4d49a")
		art.box(Vector3(x, -0.27, 0), Vector3(0.11, 0.20, bridge_width), "735948")


func seek(seconds: float) -> void:
	super.seek(seconds)
	var phase := fposmod(seconds + delay, period)
	visible = is_open_at(seconds)
	$Floor.collision_layer = int(visible)
	art.position.y = -0.38 * smoothstep(open_seconds - 0.8, open_seconds, phase)
