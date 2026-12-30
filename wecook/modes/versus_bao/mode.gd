extends "res://modes/versus/mode.gd"
## Both chefs use the same shared kneading, proofing and steaming rules.
func _init()->void:
	super._init()
	title = "Bao Steam Race"
	online_title = title
	lan_title = title
	help = "Two proof racks · Two steamed buns"
	arena_title = title
	arena_help = "Knead, proof and steam mantou or filled pork bao."
	directory = "wecook-bao-race"
	version = 3 # Both racers must use the same moved forming station, same wire schema.
	hello_suffix = PackedByteArray()
	entry_level = 37
	kitchen_scene_path = Arena.SCENES[4]
	kitchen_rules_override = preload("res://modes/versus/levels/bao_arena/rules.tres")


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
