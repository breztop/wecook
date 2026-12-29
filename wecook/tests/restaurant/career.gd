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
	# Shared recipes and logistics now have independent focused suites.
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
