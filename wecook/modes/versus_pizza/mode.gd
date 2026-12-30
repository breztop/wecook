extends "res://modes/versus/mode.gd"
## Independent oven race using the shared pizza and score-only room rules.
func _init()->void:
	super._init()
	title = "Pizza Oven Race"
	online_title = title
	lan_title = title
	help = "Two ovens · Return trays and wash plates"
	arena_title = title
	arena_help = "Bake three pizzas, return both trays and wash plates."
	directory = "wecook-pizza-race"
	version = 1
	hello_suffix = PackedByteArray()
	entry_level = 12
	kitchen_scene_path = Arena.SCENES[5]
	kitchen_rules_override = preload("res://modes/versus/levels/pizza_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
