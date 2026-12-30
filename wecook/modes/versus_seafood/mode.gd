extends "res://modes/versus/mode.gd"
## Independent seafood race using the shared catch/rinse/steam and score-only room rules.
func _init()->void:
	super._init()
	title = "Seafood Steam Race"
	online_title = title
	lan_title = title
	help = "Catch, rinse and steam two seafood dishes"
	arena_title = title
	arena_help = "Catch and rinse crab or lobster, steam and wash plates."
	directory = "wecook-seafood-race"
	version = 1
	hello_suffix = PackedByteArray()
	entry_level = 20
	kitchen_scene_path = Arena.SCENES[6]
	kitchen_rules_override = preload("res://modes/versus/levels/seafood_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
