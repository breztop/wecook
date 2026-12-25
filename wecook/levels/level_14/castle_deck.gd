extends "res://levels/shared/chapter_deck.gd"

# The original authored rectangular collision footprint remains authoritative.
# An independent editable scene supplies the island's decorative surface.
@export var island_visual:PackedScene

func _ready()->void:
	super._ready()
	for node in art.get_children():node.free()
	art.add_child(island_visual.instantiate())

func _tiles()->void:
	# No procedural mesh creation: the existing deck logic creates collision,
	# then the authored visual scene replaces its generic display.
	pass
