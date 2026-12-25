extends "res://levels/level_15/desert_scenery_base.gd"

# Static oasis market, island foundations, plants and props are authored in
# oasis_market_decor.tscn, referenced directly by the kitchen scene.
# Lower only the underlying regional ground down to the visible underpass.
func _ready() -> void:
	super._ready()
	water.position.y=-3.05
