extends "res://tests/restaurant/shared_cooking.gd"
const Course := preload("res://modes/restaurant/data/tutorial_course.gd")
const District := preload("res://ui/district.gd")

func cut(r, source: String):
	use(r,source)
	use(r,"board")
	process(r,"board",Menu.rules(r.s.family).chop_time)

func prepare(r, dish: String):
	var id := Menu.item_id(dish)
	match id:
		I.SALAD_DISH:
			salad(r)
		I.TOMATO_SALAD_DISH:
			salad(r)
			use(r,"counter")
			cut(r,"redfruit")
			use(r,"board")
			use(r,"counter")
			use(r,"counter")
		I.FRIES_DISH:
			cut(r,"potato")
			use(r,"board")
			use(r,"fryer")
			process(r,"fryer",Menu.rules(r.s.family).cook_time)
			use(r,"rack")
			use(r,"fryer")
		I.BURGER_DISH,I.CHEESEBURGER_DISH:
			cut(r,"raw")
			use(r,"board")
			use(r,"grill")
			process(r,"grill",Menu.rules(r.s.family).cook_time)
			use(r,"rack")
			use(r,"grill")
			use(r,"bun")
			if id == I.CHEESEBURGER_DISH:
				use(r,"counter")
				cut(r,"cheese")
				use(r,"board")
				use(r,"counter")
				use(r,"counter")
		I.FISH_PLATE,I.FISH_ROLL:
			if id == I.FISH_ROLL:
				use(r,"rice")
				use(r,"stove")
				process(r,"stove",Menu.rules(r.s.family).boil_time)
			cut(r,"catch")
			use(r,"rack")
			use(r,"board")
			if id == I.FISH_ROLL:
				use(r,"nori")
				use(r,"stove")
		I.PIZZA_DISH,I.SALAMI_PIZZA_DISH:
			var ingredients := ["dough","redfruit","cheese"]
			if id == I.SALAMI_PIZZA_DISH:
				ingredients.append("link")
			for raw in ingredients:
				cut(r,raw)
				use(r,"board")
				use(r,"tray")
			use(r,"tray")
			use(r,"oven")
			process(r,"oven",Menu.rules(r.s.family).bake_time)
			use(r,"rack")
			use(r,"oven")

func run():
	check(District.SHOPS.size()==9,"6 lessons plus management stops")
	for stop in 6:
		var opt := Course.options(stop)
		var r := Rules.new(2,opt.mode,0,0,0,1,"standard",12,opt.chapter)
		var s := r.s
		check(s.chapter==stop+1 and Rules.Day.menu(s)==Course.menu(stop+1),"course selection")
		check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","open course")
		check(s.total==Course.CUSTOMERS[stop][0],"configured guest count")
		check(s.pending.is_empty() and s.events.is_empty(),"no random policies")
		for _step in 300:
			r.tick(.1)
			if not s.guests.is_empty() and s.guests[0].state=="order":break
		if s.guests.is_empty() or s.guests[0].state!="order":
			check(false,"first guest reachable")
			continue
		var guest = s.guests[0]
		check(r.use(0,guest.table)=="已点餐","order")
		prepare(r,guest.main)
		check(s.hands[0]==guest.main,"cook first order lesson %d: %s"%[stop+1,guest.main])
		check(r.use(0,guest.table)=="上菜","serve")
		r.tick(5.1)
		check(s.served==1,"credit sale")
		# Validate every second recipe against the installed subset too.
		if Course.menu(stop+1).size()>1:
			var r2 := Rules.new(1,"quick",0,0,0,1,"standard",12,stop+1)
			r2.advance([Vector2i(-1,-2)])
			var dish: String = Course.menu(stop+1)[1]
			prepare(r2,dish)
			check(r2.s.hands[0]==dish,"second variant %s"%dish)
		print("Tutorial %d %s: %s" % [stop+1,Course.NAMES[stop],str(Rules.Day.menu(s))])
	print("Tutorial course flow: %d failures"%errors)
	quit(int(errors!=0))
