extends "res://modes/versus/mode.gd"
## One canonical independent kitchen per seat, with wrap rules only.
func _init() -> void:
	super._init()
	title = "Burrito Relay Race"
	online_title = title
	lan_title = title
	help = "Two prep wings · Three burritos · Wash plates"
	arena_title = title
	arena_help = "Boil rice, fry chopped filling and add a tortilla."
	directory = "wecook-wrap-race"
	version = 1
	hello_suffix = PackedByteArray()
	entry_level = 9
	kitchen_scene_path = Arena.SCENES[9]
	kitchen_rules_override = preload("res://modes/versus/levels/wrap_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
