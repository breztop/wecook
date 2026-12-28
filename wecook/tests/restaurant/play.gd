extends SceneTree

const Map = preload("res://modes/restaurant/levels/corner.gd")
var game
var s
var checks = 0
var errors = 0


func _init():
	run.call_deferred()


func check(ok: bool, msg: String):
	checks += 1
	if not ok:
		errors += 1
		printerr(msg)


func key(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)


func stand(i, cell, facing):
	var chef = game.room.chefs[i]
	chef.position = Map.world(cell)
	chef.velocity = Vector3.ZERO
	chef.face(facing)


func interact(i, station):
	var cell = s.stations[station].cell
	stand(i, cell + Vector2i.DOWN, Vector3.FORWARD)
	check(game.room.aim(i, s).id == station, "aim " + str(station))
	key(KEY_E if i == 0 else KEY_SLASH)
	game.room.draw(s, .016)


func run():
	root.size = Vector2i(1280, 720)
	game = preload("res://modes/restaurant/game/game.tscn").instantiate()
	root.add_child(game)
	game.command("duo")
	s = game.rules.s
	await physics_frame
	interact(1, 9)
	check(game.room.previews[1].visible, "floor preview")
	stand(1, Vector2i(-5, 0), Vector3.FORWARD)
	key(KEY_SLASH)
	check(s.stations[9].cell == Vector2i(-5, -1), "move counter")
	key(KEY_ENTER)
	check(s.phase == "open", "opening")
	for i in 18:
		game.rules.tick(.26)
		game.room.draw(s, .26)
	check(s.guests[0].state == "order", "customer seated")
	var table = s.guests[0].table
	interact(1, table)
	check(game.room.customers[0].ticket.visible, "dish ticket")
	interact(0, 0)
	interact(0, 1)
	interact(1, 2)
	interact(1, 3)
	game.rules.tick(4.2)
	game.room.draw(s, .016)
	check(game.room.stations[1].steam.visible, "grill steam")
	interact(0, 1)
	interact(0, 3)
	interact(1, 6)
	interact(1, 3)
	interact(1, 3)
	check(s.hands[1] == "burger", "P2 holds plated burger")
	interact(1, table)
	game.rules.tick(5.1)
	interact(1, table)
	interact(1, 7)
	check(s.money == 10 and s.stations[7].item == "dirty", "dirty dishes")
	game.drive(1, Vector2.ZERO, true, .016)
	game.rules.tick(1)
	stand(1, Vector2i.ZERO, Vector3.FORWARD)
	game.drive(1, Vector2.ZERO, true, .016)
	game.rules.tick(3)
	check(s.stations[7].item == "dirty", "wash stopped")
	stand(1, Vector2i(3, -3), Vector3.FORWARD)
	game.drive(1, Vector2.ZERO, false, .016)
	game.drive(1, Vector2.ZERO, true, .016)
	game.rules.tick(2.1)
	interact(1, 7)
	interact(1, 6)
	check(s.stock == 4, "clean plates returned")
	for i in 450:
		game.rules.tick(.5)
		game.room.draw(s, .02)
	game.screen()
	check(s.phase == "lost" and game.ui.page == "overlay", "loss overlay")
	game.command("restart")
	check(game.rules.s.phase == "prep" and game.rules.s.money == 0, "restart")
	game.command("leave")
	check(game.ui.page == "hq", "home")
	game.queue_free()
	await process_frame
	print("Play: ", checks, " checks, ", errors, " failures")
	quit(int(errors > 0))
