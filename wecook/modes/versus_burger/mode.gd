extends "res://modes/versus/mode.gd"
## Independent burger race using the shared cooking and score-only room rules.
func _init()->void:
	super._init()
	title = "Burger Race"
	online_title = title
	lan_title = title
	help = "Two pans · Three burgers · Wash plates"
	arena_title = title
	arena_help = "Chop beef, roast patties, add bun and toppings, and wash plates."
	directory = "wecook-burger-race"
	version = 1
	hello_suffix = PackedByteArray()
	entry_level = 11
	kitchen_scene_path = Arena.SCENES[7]
	kitchen_rules_override = preload("res://modes/versus/levels/burger_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
