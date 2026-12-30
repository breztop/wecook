extends "res://modes/versus/mode.gd"
## Distinct registered race. Reuses the independent score-only race session
## and its existing wire messages; older peers reject unknown mode IDs.

func _init()->void:
	super._init()
	title = "Canal Heat Race"
	online_title = "Canal Heat Race"
	lan_title = "Canal Heat Race"
	help = "Two sushi dishes · Heat and wash"
	arena_title = "Canal Heat Race"
	arena_help = "Cook rice, slice fish and wash plates."
	directory = "wecook-heat-race"
	version = 3 # Both peers must use the same relocated nori and staging counter. Wire schema unchanged.
	hello_suffix = PackedByteArray()
	entry_level = 1
	kitchen_scene_path = Arena.SCENES[2]
	kitchen_rules_override = preload("res://modes/versus/levels/heat_arena/rules.tres")


func setup_hud() -> void:
	super.setup_hud()
	# Base positioning centers the hand panel when feedback is hidden.
	# Retain normal safe-area spacing now that the live plate panel is shown.
	game.hud.players[0].position.x=247


func update_hud(view) -> void:
	super.update_hud(view)
	game.hud.show_race_status(view)
