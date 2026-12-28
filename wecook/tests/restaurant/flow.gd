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


func count_plates(s: Dictionary):
	var count = s.stock
	for m in s.stations:
		count += int(m.item in ["plate", "dirty", "burger", "deluxe"])
	for hand in s.hands:
		count += int(hand in ["plate", "dirty", "burger", "deluxe"])
	return count


func simulate(players):
	var rules = Rules.new(players)
	var s = rules.s
	var spots = [Vector2i(0, -2)]
	for day in range(1, 4):
		if day > 1:
			check(rules.advance(spots) == "准备开店", "next day")
			check(rules.buy("plates" if day == 3 else "washer", spots) == "已购买", "purchase")
		check(rules.advance(spots) == "开始营业", "start")
		var n = 0
		while s.phase == "open" and n < 1600:
			n += 1
			rules.tick(.5)
			for g in s.guests:
				if g.state != "order":
					continue
				var p = s.served % players
				var table = g.table
				check(rules.use(p, table) == "已点餐", "order")
				check(rules.use(p, table) == "请核对订单", "reject wrong dish")
				for id in [0, 1, 2, 3]:
					rules.use(p, id)
				rules.tick(4.1)
				rules.use(p, 1)
				rules.use(p, 3)
				if g.dish == "deluxe":
					rules.use(p, 4)
					rules.use(p, 3)
				for id in [6, 3, 3]:
					rules.use(p, id)
				check(s.hands[p] == g.dish, "assembled")
				check(rules.use(p, table) == "上菜", "serve")
				rules.tick(5.1)
				check(rules.use(p, table) == "收盘", "collect")
				var sink = 7 if day == 1 else s.stations.size() - 1
				rules.use(p, sink)
				rules.workers = [7, 7]
				rules.tick(1.6)
				check(s.stations[sink].item == "dirty", "work not doubled")
				rules.tick(1.5)
				rules.use(p, sink)
				rules.use(p, 6)
				check(s.stock == s.plates and count_plates(s) == s.plates, "plates conserved")
		check(s.phase == ("won" if day == 3 else "summary"), "day %d complete" % day)
		check(s.rep == 3 and s.spawned == s.total, "reputation")
	check(s.served == (18 if players == 1 else 27), "served")
	print("days: ", players, " player(s), ", s.served, " served, $", s.money)


func edge_cases():
	var rules = Rules.new(2)
	var s = rules.s
	var spot = [Vector2i(0, -2)]
	check(rules.buy("grill", spot) == "金币不足", "budget")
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
	rules.use(0, 0)
	rules.use(0, 1)
	s.paused = true
	rules.tick(11)
	check(s.stations[1].item == "raw", "pause")
	s.paused = false
	rules.tick(11)
	check(s.stations[1].item == "burnt", "burn")
	rules.use(0, 1)
	rules.use(1, 1)
	check(s.hands == ["burnt", ""], "single pickup")
	rules.use(0, 8)
	check(s.hands[0] == "", "trash")
	for i in 500:
		rules.tick(.5)
	check(s.phase == "lost", "timeout")


func geometry(ui):
	for panel in ui.root.get_children():
		if panel is PanelContainer:
			var rect = panel.get_rect()
			print(ui.page, " ", rect)
			check(ui.root.get_rect().grow(1).encloses(rect), "onscreen " + ui.page)


func run():
	root.size = Vector2i(1280, 720)
	simulate(1)
	simulate(2)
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
	chef.position = Map.world(Vector2(-4, -3))
	chef.face(Vector3.FORWARD)
	game.local_action(0, "use")
	check(game.rules.s.hands[0] == "raw", "facing")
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
	var frame = [17, game.rules.s, game.motion(), 4]
	var packet = Net.encode(frame)
	print("snapshot: ", packet.size(), " bytes")
	net.playing = true
	var replica = []
	net.state_received.connect(func(data): replica.append(data))
	net.receive(1, packet)
	net.receive(1, Net.encode([15, game.rules.s, game.motion(), 2]))
	check(replica.size() == 1 and replica[0][1].hands[0] == "raw", "snapshot ordering")
	net.playing = false
	game.home()
	await process_frame
	game.queue_free()
	await process_frame
	print(checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
