extends "res://levels/shared/chapter_deck.gd"

const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")

# The original authored rectangular collision footprint remains authoritative.
# An independent editable scene supplies the island's decorative surface.
@export var island_visual:PackedScene

func _ready()->void:
	super._ready()
	for node in art.get_children():node.free()
	var surface := island_visual.instantiate()
	art.add_child(surface)
	StaticBatch.batch_region(surface, 0.0)

func _tiles()->void:
	# No procedural mesh creation: the existing deck logic creates collision,
	# then the authored visual scene replaces its generic display.
	pass
