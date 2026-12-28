extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Menu = Rules.Menu
const Layout = Rules.Layout
const Map = Rules.Map
const Logistics = Rules.Automation
var errors = 0
var checks = 0


func _init():
	run.call_deferred()


func check(ok, reason):
	checks += 1
	if not ok:
		errors += 1
		if errors < 15:
			printerr("FAIL: ", reason)


func find(s, kind):
	for i in s.stations.size():
		if s.stations[i].kind == kind:
			return i
	return -1


func ingredient(r, key):
	var s = r.s
	if not Menu.origins.has(key):
		r.use(0, find(s, key))
	else:
		var edge = Menu.origins[key]
		ingredient(r, edge[1])
		var id = find(s, edge[0])
		r.use(0, id)
		r.workers[0] = id
		var dt = Menu.Book.TIMES[edge[0]] + {"medium_meat": 2.1, "well_meat": 4.1}.get(key, .01)
		Rules.Cooking.tick(s, r.workers, dt)
		r.use(0, id)
		while s.stations[id].units > 0:
			Rules.Cooking.extract(s, s.stations[id])
	check(s.hands[0] == key, "ingredient " + key)


func recipes():
	for i in 8:
		var r = Rules.new(1, "practice", i, 0, i, 101)
		r.advance([Vector2i(-1, -2)])
		var counter = find(r.s, "counter")
		for dish in Menu.family(i):
			for key in Menu.components[dish]:
				ingredient(r, key)
				r.use(0, counter)
			r.use(0, find(r.s, "rack"))
			r.use(0, counter)
			r.use(0, counter)
			check(r.s.hands[0] == dish, "recipe " + dish + " got " + r.s.hands[0])
			r.s.hands[0] = ""


func factory():
	var r = Rules.new(1, "practice")
	var s = r.s
	s.stations = []
	for i in 7:
		s.stations.append(
			Layout.machine(
				["raw", "grab", "grill", "grab", "belt", "belt", "counter"][i], Vector2i(i, 0), 1
			)
		)
	for i in 40:
		Rules.Cooking.tick(s, [], .2)
		Logistics.step(s)
	check(s.stations.back().item == "meat", "auto meat")
	s.stations = []
	for kind in ["return", "grab", "washer", "grab", "rack"]:
		s.stations.append(Layout.machine(kind, Vector2i(s.stations.size(), 0), 1))
	s.stations[0].item = "dirty"
	s.stock = 0
	for i in 60:
		Rules.Cooking.tick(s, [], .2)
		Logistics.step(s)
	check(s.stock == 1, "wash loop")
	s.stations = []
	for i in 4:
		s.stations.append(
			Layout.machine(
				"belt",
				[Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN][i],
				[1, 0, 3, 2][i]
			)
		)
	s.stations[0].item = "plate"
	for i in 300:
		Logistics.step(s)
		check(s.stations.filter(func(m): return m.item == "plate").size() == 1, "conservation")


func service():
	var r = Rules.new(4, "career", 0, 1, 0, 2)
	var s = r.s
	for option in ["starter", "sweet", "extra"]:
		s.phase = "summary"
		s.pending = [option]
		check(r.choose(option, Layout.SPAWNS), "side course")
	s.phase = "prep"
	for day in range(1, 13):
		check(r.advance(Layout.SPAWNS) == "开始营业", "day start")
		for tick in 1800:
			r.tick(.5)
			for g in s.guests:
				if g.state == "order":
					r.use(0, r.customers._station(g))
				if g.state == "wait" and s.stock > 0:
					if g.dish in Menu.PRICES:
						s.stock -= 1
					s.hands[0] = g.dish
					r.use(0, r.customers._station(g))
				if g.table >= 0 and s.stations[g.table].item == "dirty":
					r.use(0, g.table)
					s.hands[0] = ""
					s.stock += 1
			if s.phase != "open":
				break
		check(s.phase == ("won" if day == 12 else "summary"), "end of day " + str(day))
		if s.pending:
			check(s.pending.size() == 3 and r.choose(s.pending[0], Layout.SPAWNS), "choice")
		if day < 12:
			r.advance(Layout.SPAWNS)
	check(s.served >= 180 and s.rep == 5, "long campaign served " + str(s.served))


func bounds(ui):
	await process_frame
	await process_frame
	for panel in ui.root.get_children():
		if panel is PanelContainer:
			check(
				ui.root.get_rect().grow(1).encloses(panel.get_rect()),
				str(ui.page, panel.get_rect())
			)


func run():
	root.size = Vector2i(1280, 720)
	recipes()
	factory()
	service()
	var game = Game.instantiate()
	root.add_child(game)
	game.store = preload("res://modes/restaurant/game/store.gd").new("user://automated-tests/")
	game.ui.store = game.store
	game.ui.Language.install("en")
	game.ui.home()
	await bounds(game.ui)
	check(game.ui.tr("设置") == "Settings", "English menu")
	game.ui.Language.install("zh_CN")
	game.ui.headquarters()
	await bounds(game.ui)
	game.ui.players = 4
	game.ui.family = 3
	game.command("campaign")
	await bounds(game.ui)
	check(game.room.chefs[3].visible, "P4")
	game.command("shop")
	await bounds(game.ui)
	game.command("buy", "counter")
	game.command("back")
	check(game.store.read("slot_1").money == 65, "save")
	game.command("guide")
	await bounds(game.ui)
	game.command("back")
	game.command("advance")
	await physics_frame
	game.home()
	game.command("load", "1")
	check(
		game.rules.s.money == 65 and game.rules.s.players == 4 and game.rules.s.phase == "prep",
		"resume"
	)
	var file = FileAccess.open(game.store.base + "slot_1.save", FileAccess.WRITE)
	file.store_8(0)
	file.close()
	check(game.store.read("slot_1").money == 65, "backup")
	game.command("practice")
	game.command("advance")
	await physics_frame
	game.queue_free()
	await process_frame
	print("Career: ", checks, " checks, ", errors, " failures")
	quit(int(errors > 0))
