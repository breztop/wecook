extends SceneTree
## Two-cook replay using the real shared hand actions, timers, guest routes,
## and restaurant accounting. Grid-distance travel budgets approximate walking
## and turning; this is not an input/controller or human-score benchmark.
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const Map := Rules.Map
const Menu := Rules.Menu
const I := Menu.I
const DT := 0.25
var r: Rules
var positions := [Vector2i.ZERO, Vector2i.ZERO]
var queues := [[], []]
var active := [{}, {}]
var remaining := [0.0,0.0]
var claimed := {}
var cleaning := {}
var occupied := {}
var failures := 0
var checks := 0
var total_time := 0.0
var all_types := {}
var all_dishes := {}
const FinaleTutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const FinaleGame:=preload("res://modes/restaurant/game/game.tscn")
var finale_game
var finale_output:=""
func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func find_kind(kind: String, nth := 0) -> int:
	for i in r.s.stations.size():
		if r.s.stations[i].kind != kind: continue
		if nth == 0: return i
		nth -= 1
	check(false,"missing "+kind)
	return -1

func action(kind: String, id: int, seconds := 0.0) -> Dictionary:
	return {"kind":kind,"id":id,"seconds":seconds}

func approach(p: int, id: int) -> int:
	# BFS to an accessible adjacent square, never through a station.
	var m: Dictionary = r.s.stations[id]
	var targets := {}
	for cell in Map.blocks(m):
		for d in Map.DIRECTIONS:
			var neighbor: Vector2i = cell + d
			if Map.BOUNDS.has_point(neighbor) and not occupied.has(neighbor):
				targets[neighbor] = true
	var path := [positions[p]]
	var distance := {positions[p]:0}
	var cursor := 0
	while cursor < path.size():
		var cell: Vector2i = path[cursor]
		cursor += 1
		if targets.has(cell):
			positions[p] = cell
			return distance[cell]
		for d in Map.DIRECTIONS:
			var next: Vector2i = cell+d
			if Map.BOUNDS.has_point(next) and not occupied.has(next) and not distance.has(next):
				distance[next] = distance[cell]+1
				path.append(next)
	check(false,"station unreachable %s" % m.kind)
	return 0

func make_pizza(p: int,g: Dictionary) -> Array:
	var a := []
	var target: int = g.pickup if g.pickup >= 0 else g.table
	var board := find_kind("board",p)
	var tray := find_kind("tray",p)
	var oven := find_kind("oven",p)
	a.append(action("order",target))
	var ingredients := ["dough","redfruit","cheese"]
	match Menu.item_id(g.dish):
		I.SALAMI_PIZZA_DISH: ingredients.append("link")
		I.CHICKEN_PIZZA_DISH: ingredients.append("hen")
	for raw in ingredients:
		a.append(action("use",find_kind(raw,p if raw in ["dough","redfruit","cheese"] else 0)))
		a.append(action("use",board))
		a.append(action("work",board,Menu.rules(r.s.family).chop_time+DT))
		a.append(action("use",board))
		a.append(action("use",tray))
	a.append(action("use",tray))
	a.append(action("use",oven))
	a.append(action("use",find_kind("rack",p)))
	a.append(action("bake",oven))
	a.append(action("use",oven))
	a.append(action("serve",target))
	a.append(action("use",oven))
	a.append(action("use",tray))
	return a

func pick_tasks(p: int):
	var s := r.s
	if s.hands[p] != "": check(false,"idle cook still holding "+s.hands[p]); return
	var available := []
	for i in s.stations.size():
		var m: Dictionary = s.stations[i]
		if m.kind == "table" and m.item == "dirty" and not cleaning.has(i):
			available.append(i)
	if s.stock <= 2 and not available.is_empty():
		clean_plate(p,available[0]); return
	for i in s.guests.size():
		if claimed.has(i): continue
		var g: Dictionary = s.guests[i]
		if g.state not in ["order","wait"]: continue
		if r.customers.party(s,g).any(func(x): return x.state == "enter"): continue
		claimed[i] = true
		queues[p] = make_pizza(p,g)
		return
	if not available.is_empty(): clean_plate(p, available[0])

func clean_plate(p: int,id: int):
	cleaning[id]=true
	var sink := find_kind("sink")
	queues[p] = [action("collect",id),action("use",sink),action("work",sink,Menu.rules(r.s.family).wash_time+DT)]

func begin_action(p: int):
	if queues[p].is_empty(): pick_tasks(p)
	if queues[p].is_empty(): return
	var a: Dictionary = queues[p].pop_front()
	active[p] = a
	var cells := approach(p,a.id)
	# Straight walk = .23s/tile at campaign speed; allow turns and reactions.
	remaining[p] = .30 + .28*cells
	if a.kind == "work":
		r.workers[p] = a.id
		remaining[p] += a.seconds

func step_actor(p: int):
	if active[p].is_empty():
		begin_action(p)
		return
	var a: Dictionary = active[p]
	if remaining[p] > 0:
		remaining[p] -= DT
		return
	if a.kind == "bake" and Rules.Cooking.processing(r.s,r.s.stations[a.id]) > 0:
		return
	match a.kind:
		"work":
			r.workers[p] = -1
		"bake", "walk":
			pass
		"order":
			var g: Dictionary = r.s.guests[r.s.stations[a.id].guest]
			if g.state == "order":
				check(r.use(p,a.id) == "已点餐","take order")
			else: check(g.state=="wait","party already ordered")
		"serve":
			var result := r.use(p,a.id)
			check(result in ["上菜","外带已交付"], "serve "+result)
		"collect":
			check(r.use(p,a.id)=="收盘","collect dirty plate")
			cleaning.erase(a.id)
		_:
			var result := r.use(p,a.id)
			check(result in ["拿取","放下"],"use %s: %s hand=%s item=%s day=%d time=%.2f"%[r.s.stations[a.id].kind,result,r.s.hands[p],r.s.stations[a.id].item,r.s.day,r.s.elapsed])
	active[p] = {}

func finale_snap(name:String)->void:
	if finale_output.is_empty():return
	var workers_before:=r.workers.duplicate()
	finale_game.screen()
	r.workers=workers_before
	for p in 2:finale_game.room.chefs[p].position=Map.world(Vector2(positions[p]))
	finale_game.room.draw(r.s,1.0)
	finale_game.ui.update(r.s,finale_game.contexts())
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(finale_output.path_join(name+".png"))==OK,"real scene screenshot")
	print("FINALE_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():finale_output=args[0]
	if not finale_output.is_empty():
		root.size=Vector2i(1200,675)
		TranslationServer.set_locale("zh_CN")
		finale_game=FinaleGame.instantiate();root.add_child(finale_game);finale_game.set_physics_process(false)
		finale_game.begin(2,{"mode":"quick","chapter":6,"seed":1})
		r=finale_game.rules
	else:r = Rules.new(2,"quick",0,0,0,1,"standard",12,6)
	var spawn := Rules.Layout.SPAWNS.slice(0,2)
	check(r.s.limit==5,"five-day finale")
	check(r.s.plates==6,"six plates")
	check(Rules.Layout.seats(r.s.stations).size()==6,"two dining clusters")
	var sink_cell:Vector2i=r.s.stations[find_kind("sink")].cell
	check(sink_cell.y==-1 and absi(sink_cell.x)<=3,"shared sink close to dining aisle")
	positions=spawn.duplicate()
	await finale_snap("prep")
	for day in range(1,6):
		if day > 1: check(r.advance(spawn)=="准备开店","advance day")
		if day in [2,3]:
			# Optional purchases use yesterday's actual earnings. Branch the
			# test state, so the unassisted service replay stays reproducible.
			var branch := Rules.new(2,"quick",0,0,0,1,"standard",12,6)
			branch.restore_snapshot(r.s.duplicate(true))
			var initial_plates: int = branch.s.plates
			check(branch.buy("plates",spawn)=="已购买" and branch.s.plates==initial_plates+2,"buy clean plates")
			var patience: float = Rules.Day.patience(branch.s)
			check(branch.buy("decor",spawn)=="已购买" and Rules.Day.patience(branch.s)==patience+5.0,"decor improves patience")
			var kind := "table" if day==2 else "washer"
			var before_seats := Rules.Layout.seats(branch.s.stations).size()
			check(branch.buy(kind,spawn)=="已购买","buy "+kind)
			check(Map.accessible(branch.s.stations,spawn),"purchase remains accessible")
			if day==2: check(Rules.Layout.seats(branch.s.stations).size()==before_seats+1,"table creates working seat")
			check(branch.advance(spawn)=="开始营业","purchased layout opens")
		check(r.advance(spawn)=="开始营业","open")
		check(Map.accessible(r.s.stations,spawn),"reachable")
		check(r.customers.pickup_station >= 0,"takeout counter reachable")
		check(Rules.Day.arrival_menu(r.s).size()==mini(day,3),"menu unfolds")
		occupied = Map.occupied(r.s.stations)
		var before: int = r.s.served
		positions = spawn.duplicate()
		claimed.clear()
		cleaning.clear()
		queues = [[],[]]
		active = [{},{}]
		var peak_shown:=false
		var heating_shown:=false
		var plate_shown:=false
		for _step in 2400:
			r.tick(DT)
			if r.s.phase != "open" or failures > 0: break
			for p in 2: step_actor(p)
			if not finale_output.is_empty() and day==3:
				var advice:=FinaleTutorial.hint(r.s)
				if not heating_shown and advice.contains("披萨正在烤制"):
					heating_shown=true
					await finale_snap("heating")
				if not plate_shown and advice.contains("披萨已熟"):
					plate_shown=true
					await finale_snap("ready_pizza")
			if not finale_output.is_empty() and day==5 and not peak_shown and r.s.guests.filter(func(g):return g.state in ["order","wait","eat"]).size()>=4:
				peak_shown=true
				await finale_snap("peak")
		total_time += r.s.elapsed
		print("Day %d: %.1fs served=%d/%d missed=%d plates=%d spills=%d"%[day,r.s.elapsed,r.s.served-before,r.s.total,r.s.missed,r.s.stock,r.s.spills.size()])
		for g in r.s.guests:
			all_types[g.type]=true
			all_dishes[g.dish]=true
		check(r.s.phase==("won" if day==5 else "summary"),"day completed")
		check(r.s.served-before==r.s.total,"all guests served")
		check(r.s.accounted_day==day and r.s.total_income>0,"day revenue counted once")
		check(r.s.stock <= r.s.plates,"no duplicated plate inventory")
		if failures > 0:
			print("Hands ",r.s.hands," phase ",r.s.phase)
			break
	check(r.s.served==33 and r.s.missed==0,"33 guests")
	check(all_dishes.size()==3,"all three pizzas")
	check(all_types.has("外带") and all_types.has("家庭") and all_types.has("预约"),"advanced guest types")
	check(total_time >= 1000.0 and total_time <= 1500.0,"service duration range")
	print("Finale: %.1fs simulated service, %d checks, %d failures, %s / %s"%[total_time,checks,failures,str(all_dishes.keys()),str(all_types.keys())])
	if is_instance_valid(finale_game):
		finale_game.queue_free()
		await process_frame
	quit(int(failures>0))
