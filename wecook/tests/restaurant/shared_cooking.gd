extends SceneTree
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const Menu := Rules.Menu
const I := Menu.I
const State := Menu.State
var errors := 0
func _initialize(): run.call_deferred()
func check(ok: bool, why: String):
	if not ok:
		errors += 1
		push_error(why)
func find(r, kind: String) -> int:
	for i in r.s.stations.size():
		if r.s.stations[i].kind == kind: return i
	check(false, "Missing " + kind)
	return -1
func use(r, kind: String):
	var id := find(r,kind)
	if id >= 0: r.use(0,id)
func process(r, kind: String, time: float):
	r.workers[0] = find(r,kind)
	Rules.Cooking.tick(r.s,r.workers,time+.01)
	r.workers[0] = -1
func salad(r,p := 0):
	r.use(p,find(r,"lettuce"))
	r.use(p,find(r,"board"))
	r.workers[p] = find(r,"board")
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(2).chop_time+.01)
	r.workers[p] = -1
	r.use(p,find(r,"rack"))
	r.use(p,find(r,"board"))


func tutorial(players: int):
	var r := Rules.new(players,"quick")
	var s := r.s
	var spawn := Rules.Layout.SPAWNS.slice(0,players)
	var deco := find(r,"decor")
	check(r.arrange(0,deco,Vector2i.ZERO,false,spawn).begins_with("面向"),"pick decoration")
	check(r.arrange(0,-1,Vector2i(-5,2),false,spawn) == "已放置", "place decoration")
	for day in range(1,4):
		if day > 1: check(r.advance(spawn)=="准备开店","next tutorial day")
		check(r.advance(spawn)=="开始营业","open tutorial day")
		check(s.total==2,"exactly two guests")
		var served_today := 0
		for _step in 1000:
			r.tick(.4)
			for g in s.guests:
				if g.state != "order": continue
				var p := served_today % players
				check(r.use(p,g.table)=="已点餐","seat and order")
				check(r.use(p,g.table)=="请核对订单","empty hand rejected")
				salad(r,p)
				check(s.hands[p]==Menu.key(I.SALAD_DISH),"shared recipe plated")
				check(r.use(p,g.table)=="上菜","serve")
				served_today += 1
			for m in s.stations:
				if m.kind == "table" and m.item == "dirty":
					var p := 0
					r.use(p,s.stations.find(m))
					r.use(p,find(r,"sink"))
					r.workers[p]=find(r,"sink")
					Rules.Cooking.tick(s,r.workers,Menu.rules(2).wash_time+.01)
					r.workers[p]=-1
			if s.phase != "open": break
		check(s.phase == ("won" if day == 3 else "summary"),"tutorial day completion")
		check(served_today == 2 and s.stock == s.plates,"service / inventory conserved")
	check(s.served==6 and s.missed==0,"three days six customers")


func burger():
	var r := Rules.new(1,"practice",0)
	r.advance([Vector2i(-1,-2)])
	use(r,"raw")
	use(r,"board")
	process(r,"board",Menu.rules(0).chop_time)
	use(r,"board")
	use(r,"grill")
	process(r,"grill",Menu.rules(0).cook_time)
	use(r,"rack")
	use(r,"grill")
	use(r,"bun")
	check(r.s.hands[0]=="burger","actual canonical burger")
	use(r,"counter")
	use(r,"cheese")
	use(r,"board")
	process(r,"board",Menu.rules(0).chop_time)
	use(r,"board")
	use(r,"counter")
	use(r,"counter")
	check(r.s.hands[0]=="deluxe","canonical cheese burger")


func pizza():
	var r := Rules.new(1,"practice",3)
	r.advance([Vector2i(-1,-2)])
	for key in ["dough","redfruit","cheese"]:
		use(r,key)
		use(r,"board")
		process(r,"board",Menu.rules(3).chop_time)
		use(r,"board")
		use(r,"tray")
	use(r,"tray")
	check(r.s.hands[0]==Menu.key(I.BASE_7),"raw assembled pizza before baking")
	use(r,"oven")
	process(r,"oven",Menu.rules(3).bake_time)
	use(r,"rack")
	use(r,"oven")
	check(r.s.hands[0]==Menu.key(I.PIZZA_DISH),"canonical baked pizza")


func run():
	var dishes := {}
	for i in Menu.Book.DISH_IDS.size():
		var required := Menu.required(i)
		print(Menu.Book.FAMILIES[i], " menu=", Menu.family(i).size(), " stations=", required)
		for id in Menu.Book.DISH_IDS[i]:
			check(not dishes.has(id),"duplicate canonical recipe")
			dishes[id] = true
			check(State.PLATE_MASK.has(id) and not Menu.graph().plan(id).is_empty(),"missing canonical graph")
		for layout in Rules.Layout.NAMES.size():
			var stations = Rules.Layout.make(layout,i,101)
			check(not stations.is_empty(),"layout %d/%d" % [i,layout])
			for key in required:
				check(stations.any(func(m): return m.kind == key), "missing required device")
	check(dishes.size() == 46,"46 canonical dishes")
	tutorial(1)
	tutorial(2)
	burger()
	pizza()
	print("Shared restaurant checks: ",errors," failures")
	quit(int(errors!=0))
