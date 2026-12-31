extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const SharedPad = preload("res://ui/touch_pad.gd")
var errors = 0


func _init():
	run.call_deferred()


func touch(id, at, pressed, cancelled := false):
	var event = InputEventScreenTouch.new()
	event.index = id
	event.pressed = pressed
	event.position = at
	event.canceled = cancelled
	root.push_input(event, true)


func drag(id, at, relative):
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = at
	event.relative = relative
	root.push_input(event, true)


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
	check(pad is SharedPad, "shared control")
	var initial_safe = preload("res://ui/screen_layout.gd").safe_rect(pad)
	check(pad.center == Vector2(initial_safe.position.x + SharedPad.CENTER.x, initial_safe.end.y - 210), "shared center")
	check(pad.stick.joystick_mode == VirtualJoystick.JOYSTICK_FOLLOWING, "following joystick")
	check(pad.stick.joystick_size == 176 and pad.stick.tip_size == 70, "shared joystick sizes")
	check(pad.buttons[&"use_station"] == SharedPad.KEYS[&"use_station"] + initial_safe.end - Vector2(1280,720), "shared use")
	check(pad.buttons[&"dash"] == SharedPad.KEYS[&"dash"] + initial_safe.end - Vector2(1280,720), "shared dash")
	check(not pad.buttons.has(&"work"), "no separate work button")
	check(not pad.buttons.has(&"rotate"), "empty hand no rotation")
	check(game.ui._hud_shop.position.x >= initial_safe.position.x + 12, "shop respects user margin")
	check(game.ui._hud_right.position.x + game.ui._hud_right.size.x <= initial_safe.end.x - 11, "right respects user margin")
	var presses: Array[String] = []
	pad.pressed.connect(func(action): presses.append(action))
	touch(1, pad.center, true)
	drag(1, pad.center + Vector2.RIGHT * 95, Vector2.RIGHT * 95)
	touch(2, pad.buttons[&"use_station"], true)
	check(game.controls.direction(0).x > .9 and game.controls.work(0), "walk and work")
	check(game.controls.direction(1) == Vector2.ZERO and not game.controls.work(1), "local player owns touch")
	touch(1, pad.center, false)
	check(game.controls.direction(0) == Vector2.ZERO and game.controls.work(0), "independent fingers")
	touch(2, pad.buttons[&"use_station"], false, true)
	check(not game.controls.work(0), "canceled work release")
	touch(4, pad.buttons[&"use_station"], true)
	touch(5, pad.buttons[&"use_station"], true)
	touch(4, pad.buttons[&"use_station"], false)
	touch(5, pad.buttons[&"use_station"], false)
	check(presses == ["use","use"], "one shot, one owner")
	pad.update_context("Place",true,true)
	check(pad.buttons.has(&"rotate"), "carrying furniture shows rotate")
	touch(6, pad.buttons[&"rotate"], true)
	touch(6, pad.buttons[&"rotate"], false)
	check(presses == ["use", "use", "rotate"], "rotate action")
	pad.update_context("Take",true,false)
	check(not pad.buttons.has(&"rotate"), "released furniture hides rotation")
	game.command("advance")
	await physics_frame
	pad = game.controls.touch
	check(not pad.buttons.has(&"rotate"), "service no rotation")
	touch(3, pad.buttons[&"dash"], true)
	touch(3, pad.buttons[&"dash"], false)
	check(game.room.chefs[0].cooldown > 0, "touch dash")
	touch(7, pad.center, true)
	drag(7, pad.center + Vector2.RIGHT * 95, Vector2.RIGHT * 95)
	touch(8, pad.buttons[&"use_station"], true)
	game.command("pause")
	check(is_instance_valid(game.controls.touch) and not game.controls.touch.visible and game.controls.touch.fingers.is_empty() and not game.controls.work(0), "shared pause hides pad and releases work")
	check(game.controls.direction(0) == Vector2.ZERO, "pause movement release")
	game.command("pause")
	game.command("guide")
	check(game.controls.touch == null, "guide")
	game.command("back")
	check(is_instance_valid(game.controls.touch), "touch restored")
	pad = game.controls.touch
	touch(9, pad.center, true)
	drag(9, pad.center + Vector2.RIGHT * 95, Vector2.RIGHT * 95)
	touch(10, pad.buttons[&"use_station"], true)
	pad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.controls.direction(0) == Vector2.ZERO and not game.controls.work(0), "background release")
	# Expanded safe-area layout shifts only the right buttons while the left
	# stick retains exactly the cooperative placement.
	root.size = Vector2i(1560, 720)
	await process_frame
	await process_frame
	var safe = preload("res://ui/screen_layout.gd").safe_rect(pad)
	check(pad.center == Vector2(safe.position.x + SharedPad.CENTER.x, safe.end.y - 210), "expanded stick")
	check(pad.buttons[&"dash"] == SharedPad.KEYS[&"dash"] + safe.end - Vector2(1280,720), "expanded buttons")
	check(game.controls.direction(0) == Vector2.ZERO and not game.controls.work(0), "resize release")
	game.queue_free()
	await process_frame
	print("Touch: ", errors, " failures")
	quit(int(errors > 0))
