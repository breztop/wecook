extends "res://modes/versus/mode.gd"
## Independent fried-combo race uses the existing score-only session.
func _init()->void:
	super._init()
	title = "Fry Combo Race"
	online_title = title
	lan_title = title
	help = "Two fryers · Three fried dishes"
	arena_title = title
	arena_help = "Prepare potato and chicken in parallel, then combine on one plate."
	directory = "wecook-fry-race"
	version = 3 # Identical waste recovery layout on both peers; wire schema unchanged.
	hello_suffix = PackedByteArray()
	entry_level = 46
	kitchen_scene_path = Arena.SCENES[3]
	kitchen_rules_override = preload("res://modes/versus/levels/fry_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
