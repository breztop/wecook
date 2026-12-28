extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
var errors = 0


func _init():
	run.call_deferred()


func touch(pad, id, at, pressed):
	var event = InputEventScreenTouch.new()
	event.index = id
	event.pressed = pressed
	event.position = at
	pad._input(event)


func check(ok, title):
	if not ok:
		errors += 1
		printerr("FAIL ", title)


func run():
	root.size = Vector2i(1280, 720)
	var game = Game.instantiate()
	root.add_child(game)
	game.ui.touch_enabled = true
	game.command("practice")
	await process_frame
	await process_frame
	var pad = game.controls.touch
	check(pad.center.y > 0, "stick")
	touch(pad, 1, pad.center + Vector2.RIGHT * 65, true)
	touch(pad, 2, pad.buttons.work, true)
	check(game.controls.direction(0).x > .9 and game.controls.work(0), "walk and work")
	touch(pad, 1, pad.center, false)
	check(
		game.controls.direction(0) == Vector2.ZERO and game.controls.work(0), "independent fingers"
	)
	touch(pad, 2, pad.buttons.work, false)
	check(not game.controls.work(0), "work release")
	game.command("advance")
	await physics_frame
	pad = game.controls.touch
	touch(pad, 3, pad.buttons.dash, true)
	check(game.room.chefs[0].cooldown > 0, "touch dash")
	game.command("pause")
	check(game.controls.touch == null and not game.controls.work(0), "pause release")
	game.command("pause")
	game.command("guide")
	check(game.controls.touch == null, "guide")
	game.command("back")
	check(is_instance_valid(game.controls.touch), "touch restored")
	game.queue_free()
	await process_frame
	print("Touch: ", errors, " failures")
	quit(int(errors > 0))
