extends "res://levels/shared/chapter_deck.gd"

# The castle's drawbridges retain the original tile footprint and collision.
# All art follows the same deterministic room clock as its parent deck.
func _ready() -> void:
	super._ready()
	for child in art.get_children():
		child.free()
	art.box(Vector3(0, -0.23, 0), Vector3(extent.x * 2, 0.32, 1.12), "30283e")
	for i in tiles.x:
		var x := (i + 0.5) * PITCH - extent.x
		art.box(Vector3(x, -0.075, 0), Vector3(PITCH - 0.11, 0.14, 1.04), "94754e" if i % 2 else "b09162")
		for j in range(-1, 2):
			art.box(Vector3(x + j * 0.31, 0.003, 0), Vector3(0.027, 0.016, 0.96), "635044")
		for side in [-1, 1]:
			art.box(Vector3(x, 0.015, side * 0.51), Vector3(PITCH - 0.10, 0.09, 0.12), "4e3f45")
			art.box(Vector3(x, 0.065, side * 0.51), Vector3(PITCH - 0.20, 0.035, 0.055), "cba461")
			for bolt in [-1, 1]:
				art.orb(Vector3(x + bolt * 0.39, 0.07, side * 0.51), Vector3(0.10, 0.065, 0.10), "f4d49a")
		art.box(Vector3(x, -0.27, 0), Vector3(0.11, 0.20, 1.26), "735948")
