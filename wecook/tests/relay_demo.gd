extends "res://tests/level_01_flow.gd"

# An uninterrupted keyboard run, also used to record the co-op demo.
func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_relay_demo.cfg"
	game.campaign_path = ""
	root.add_child(game)
	await _frames(38)
	game.page.get_node("Briefing/Play").pressed.emit()
	await _frames(45)
	game.page.get_node("Briefing/CoOp").pressed.emit()
	kitchen = game.kitchen
	await _frames(24)
	await _sushi_visit(&"fish")
	await _go(Vector2(-5.9, -1.77))
	await _go(Vector2(-3.54,-1.77),2)
	Input.action_press("throw_food")
	await _press(&"move_right", 3)
	await _frames(34)
	await _capture("aim")
	Input.action_release("throw_food")
	await _frames(31)
	_check(kitchen.state.held_item(2) == State.Item.FISH, "P2 caught fish")
	await _use(&"prep", ceili(kitchen.state.rules.chop_time * 60) + 8, 2)
	await _use(&"prep", 1, 2)
	driver = 2
	await _sushi_visit(&"plates")
	await _capture("plated")
	_check(kitchen.state.held_item(2) == State.Item.FISH_PLATE, "P2 plated")
	await _sushi_visit(&"hatch")
	await _frames(17)
	await _capture("served")
	_check(kitchen.state.served == 1 and kitchen.state.clean_plates == 2, "relay complete")
	print("relay demo: %d failures" % failures)
	quit(int(failures > 0))


func _capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		var path := ProjectSettings.globalize_path("res://../build/" + label + ".png")
		_check(root.get_texture().get_image().save_png(path) == OK, "capture")
