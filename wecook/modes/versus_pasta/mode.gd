extends "res://modes/versus/mode.gd"
## One canonical independent kitchen per seat, with pasta rules only.
func _init() -> void:
	super._init()
	title = "Pasta Race"
	online_title = title
	lan_title = title
	help = "Two pots · Three pasta dishes · Wash plates"
	arena_title = title
	arena_help = "Boil pasta, chop and pan-fry toppings, serve and wash plates."
	directory = "wecook-pasta-race"
	version = 1
	hello_suffix = PackedByteArray()
	entry_level = 8
	kitchen_scene_path = Arena.SCENES[8]
	kitchen_rules_override = preload("res://modes/versus/levels/pasta_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
