extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Net = preload("res://modes/restaurant/network/network_session.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
var failures = 0
var checks = 0


func _init():
	run.call_deferred()


func check(ok, title: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", title)


func edge_cases():
	var rules = Rules.new(2)
	var s = rules.s
	var spot = [Vector2i(0, -2)]
	check(rules.buy("counter", spot) == "金币不足", "budget")
	rules.arrange(0, 0, Vector2i.ZERO, false, spot)
	check(rules.advance(spot) == "请先放好家具", "moving lock")
	check(rules.arrange(1, 0, Vector2i.ZERO, false, spot) == "请面向空闲设备", "double move")
	check(rules.arrange(0, 0, Map.DOOR, false, spot) == "这里无法摆放", "door")
	check(rules.arrange(0, 0, Vector2i(-5, -4), false, spot) == "已放置", "move")
	check(rules.arrange(0, 0, Vector2i.ZERO, true, spot) == "已旋转", "rotate")
	var blocked = s.stations.duplicate()
	for cell in [Vector2i(-1, 4), Vector2i(1, 4), Vector2i(0, 3)]:
		blocked.append(rules.machine("counter", cell))
	check(not Map.accessible(blocked, spot), "blocked door")
	rules.advance(spot)
	rules.use(0,0)
	rules.use(0,1)
	s.paused = true
	rules.workers[0] = 1
	rules.tick(11)
	check(s.stations[1].item == "lettuce", "pause")
	s.paused = false
	rules.tick(5)
	check(s.stations[1].item == Rules.Menu.key(Rules.Menu.I.CUT_LETTUCE),"shared chop")
	rules.use(0,1)
	rules.use(1,1)
	check(s.hands == [Rules.Menu.key(Rules.Menu.I.CUT_LETTUCE),""],"single pickup")
	rules.use(0,5)
	check(s.hands[0]=="","trash")
	for i in 500:
		rules.tick(.5)
	check(s.phase == "summary" and s.missed == 2, "tutorial day records missed customers")


func geometry(ui):
	if is_instance_valid(ui.gameplay) and ui.gameplay.get_node("Layout/LessonCoach").visible:
		var hint: Rect2 = ui.gameplay.get_node("Layout/LessonCoach").get_global_rect()
		check(ui.gameplay.get_node("Layout/LessonCoach").get_global_rect().encloses(ui.gameplay.get_node("Layout/LessonCoach/Text").get_global_rect()),"hint text inside paper ticket")
		check(ui.root.get_rect().grow(1).encloses(hint),"tutorial hint onscreen")
		for edge_panel in [ui._hud_shop,ui._hud_right]:
			if is_instance_valid(edge_panel):
				check(not hint.intersects(edge_panel.get_global_rect()),"tutorial hint clear of side HUD")
	for panel in ui.root.get_children():
		if panel is PanelContainer:
			var rect = panel.get_rect()
			print(ui.page, " ", rect)
			check(ui.root.get_rect().grow(1).encloses(rect), "onscreen " + ui.page)


func run():
	root.size = Vector2i(1280, 720)
	# The three-day tutorial is exercised through shared_cooking.gd.
	edge_cases()
	var game = preload("res://modes/restaurant/game/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	geometry(game.ui)
	game.ui.quick()
	await process_frame
	await process_frame
	geometry(game.ui)
	game.command("duo")
	await physics_frame
	await process_frame
	await process_frame
	geometry(game.ui)
	game.command("advance")
	await physics_frame
	await process_frame
	await process_frame
	geometry(game.ui)
	var chef = game.room.chefs[0]
	chef.position = Map.world(Vector2(-3, -3))
	chef.face(Vector3.FORWARD)
	game.local_action(0, "use")
	check(game.rules.s.hands[0] == "lettuce", "facing")
	for i in 35:
		await physics_frame
		game.drive(0, Vector2.UP, false, 1.0 / 60)
	check(chef.position.z > -4.05, "collision")
	game.command("pause")
	await process_frame
	await process_frame
	geometry(game.ui)
	game.command("pause")
	game.rules.tick(1.0)
	game.room.draw(game.rules.s, .016)
	check(game.room.customers.size() == 1, "guest model")
	var net = game.link
	var frame = [17, game.rules.kitchen.wire_state(game.rules.s), game.motion(), 17]
	var packet = Net.encode(frame)
	print("snapshot: ", packet.size(), " bytes")
	net.playing = true
	var replica = []
	net.state_received.connect(func(data): replica.append(data))
	net.receive(1, packet)
	net.receive(1, Net.encode([15, game.rules.kitchen.wire_state(game.rules.s), game.motion(), 15]))
	check(replica.size() == 1 and game.rules.s.hands[0] == "lettuce", "snapshot ordering")
	net.playing = false
	game.home()
	await process_frame
	game.queue_free()
	await process_frame
	print(checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
