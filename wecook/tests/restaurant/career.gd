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


# A real first day of cooking, with shared ingredients and processing.
# Limit/choice/accounting checks use the actual Day transitions rather than
# injecting finished dishes or pretending to wash plates for twelve days.
func service():
	var r = Rules.new(2, "career", 2, 1, 0, 2, "timed", 10)
	var s = r.s
	var spawn = Layout.SPAWNS.slice(0,2)
	var takeaway := 0
	var booked := 0
	check(r.advance(spawn) == "开始营业", "day start")
	for step in 1800:
		r.tick(.2)
		for g in s.guests:
			if g.state != "order": continue
			var id = r.customers._station(g)
			check(r.use(0,id) == "已点餐", "order")
			check(g.dish == Menu.key(Menu.I.SALAD_DISH), "canonical first-day order")
			r.use(0,find(s,"lettuce"))
			r.use(0,find(s,"board"))
			r.workers[0] = find(s,"board")
			Rules.Cooking.tick(s,r.workers,Menu.rules(2).chop_time+.01)
			r.workers[0] = -1
			r.use(1,find(s,"rack"))
			r.use(1,find(s,"board"))
			check(s.hands[1] == g.dish,"shared cooking with two players")
			var before_stock: int = s.stock
			var result: String = r.use(1,id)
			check(result in ["上菜","外带已交付"],"serve")
			if g.type == "外带":
				takeaway += 1
				check(result == "外带已交付" and g.table == -1 and s.stock == before_stock+1 and s.stations[id].item == "", "takeaway returns clean plate")
			if g.type == "预约": booked += 1
		for i in s.stations.size():
			if s.stations[i].item != "dirty": continue
			r.use(0,i)
			r.use(0,find(s,"sink"))
			r.workers[0] = find(s,"sink")
			Rules.Cooking.tick(s,r.workers,Menu.rules(2).wash_time+.01)
			r.workers[0] = -1
		if s.phase != "open": break
	check(s.phase == "summary" and s.served == s.total and s.missed == 0,"real day completed")
	check(takeaway == 1 and booked == 1,"real takeaway and booking covered")
	check(s.stock == s.plates and s.income > 0 and s.total_income == s.income,"payment and plates conserved")
	var earned = s.total_income
	Rules.Day.account(s)
	check(s.total_income == earned,"idempotent day accounting")
	check(s.pending.size() == 3 and s.pending.all(func(x): return Rules.Day.DAILY.has(x)),"three timed policies")
	check(r.advance(spawn) == "先选择一项经营方向","requires daily decision")
	var choice = s.pending[0]
	check(r.choose(choice,spawn),"choose real policy")
	var money = s.money
	check(r.advance(spawn) == "准备开店" and s.day == 2,"next day")
	check(s.money == money-Rules.Day.daily_fee(choice) and s.cost == Rules.Day.daily_fee(choice),"policy fee")
	for variant in ["timed","endless","seeded"]:
		for limit in [10,20]:
			var other = Rules.new(2,"career",2,1,0,2,variant,limit)
			var state = other.s
			check(state.limit == (limit if variant == "timed" else 12),"correct day limit")
			# Isolated boundary assertion: no artificial meals or scoring.
			state.day = state.limit
			Rules.Day.finish(state)
			check(state.phase == ("summary" if variant == "endless" else "won"),"correct final day")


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
