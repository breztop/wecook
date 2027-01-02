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
		I.FRIES_DISH,I.NUGGETS_DISH,I.COMBO_DISH:
			cut(r,"hen" if id==I.NUGGETS_DISH else "potato")
			use(r,"board")
			use(r,"fryer")
			process(r,"fryer",Menu.rules(r.s.family).cook_time)
			use(r,"rack")
			use(r,"fryer")
			if id==I.COMBO_DISH:
				use(r,"counter");cut(r,"hen");use(r,"board");use(r,"fryer")
				process(r,"fryer",Menu.rules(r.s.family).cook_time);use(r,"counter");use(r,"fryer")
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
		I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH:
			var ingredients := ["dough","redfruit","cheese"]
			if id == I.SALAMI_PIZZA_DISH:
				ingredients.append("link")
			elif id == I.CHICKEN_PIZZA_DISH:
				ingredients.append("hen")
			for raw in ingredients:
				cut(r,raw)
				use(r,"board")
				use(r,"tray")
			use(r,"tray")
			use(r,"oven")
			process(r,"oven",Menu.rules(r.s.family).bake_time)
			use(r,"rack")
			use(r,"oven")
		I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH:
			var source: String = "raw" if id==I.BEEF_PASTA_DISH else "cap" if id==I.MUSHROOM_PASTA_DISH else "redfruit"
			use(r,"noodles");use(r,"stove");process(r,"stove",Menu.rules(r.s.family).boil_time)
			cut(r,source);use(r,"board");use(r,"grill");process(r,"grill",Menu.rules(r.s.family).cook_time)
			use(r,"rack");use(r,"stove");use(r,"grill")

		I.MANTOU_DISH,I.PORK_BAO_DISH:
			use(r,"flour");use(r,"bao_mix");process(r,"bao_mix",Menu.rules(r.s.family).mix_time);use(r,"bao_mix")
			use(r,"bao_proof");process(r,"bao_proof",Menu.State.BAO_PROOF_TIME);use(r,"bao_proof")
			if id==I.PORK_BAO_DISH:
				use(r,"bao_roll");process(r,"bao_roll",Menu.State.BAO_ROLL_TIME);use(r,"bao_roll");use(r,"bao_form")
				cut(r,"pork");use(r,"board");use(r,"bao_form")
			else:use(r,"bao_form")
			process(r,"bao_form",Menu.State.BAO_FORM_TIME);use(r,"bao_form")
			use(r,"steam");process(r,"steam",Menu.rules(r.s.family).steam_time);use(r,"rack");use(r,"steam")

		I.STEAMED_CRAB_DISH,I.STEAMED_LOBSTER_DISH:
			use(r,"dirty_crab" if id==I.STEAMED_CRAB_DISH else "dirty_lobster")
			use(r,"rinse");process(r,"rinse",Menu.State.FoodRules.RINSE_TIME);use(r,"rinse")
			if id==I.STEAMED_CRAB_DISH:
				use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board")
			use(r,"steam");process(r,"steam",Menu.rules(r.s.family).steam_time);use(r,"rack");use(r,"steam")

		I.CLAM_SOUP_DISH,I.GARLIC_SCALLOPS_DISH,I.GRILLED_SQUID_DISH:
			var machine := "soup" if id==I.CLAM_SOUP_DISH else "seafood_grill"
			if id==I.CLAM_SOUP_DISH:
				use(r,"dirty_clam");use(r,"rinse");process(r,"rinse",Menu.State.FoodRules.RINSE_TIME);use(r,"rinse")
			elif id==I.GRILLED_SQUID_DISH:
				cut(r,"squid_raw");use(r,"board")
			else:use(r,"scallop_raw")
			use(r,machine);process(r,machine,Menu.rules(4).boil_time if machine=="soup" else Menu.rules(4).cook_time);use(r,"rack");use(r,machine)
		I.BEEF_WRAP_DISH,I.MUSHROOM_WRAP_DISH,I.CHICKEN_WRAP_DISH:
			var source: String = "raw" if id==I.BEEF_WRAP_DISH else "cap" if id==I.MUSHROOM_WRAP_DISH else "hen"
			use(r,"rice");use(r,"stove");process(r,"stove",Menu.rules(1).boil_time)
			use(r,"rack");use(r,"stove");use(r,"wrap");use(r,"counter")
			cut(r,source);use(r,"board");use(r,"grill");process(r,"grill",Menu.rules(1).cook_time)
			use(r,"counter");use(r,"grill")

func run():
	check(District.SHOPS.size()==Course.NAMES.size()+3,"all lessons plus stable management stops")
	for ch in Course.DAILY:
		var spec:Dictionary=Course.DAILY[ch]
		var count:int=Course.CUSTOMERS[ch-1].size()
		for key in ["menu","interval","patience","prep"]:
			check(spec[key].size()==count,"all daily fields match course length")
		if spec.has("solo_interval"):check(spec.solo_interval.size()==count and spec.solo_interval.all(func(x):return x>0),"positive solo spacing")
		var prior:=0
		for day in range(1,count+1):
			var size:int=Course.daily_value(ch,day,"menu",0)
			check(size>=prior and size<=Course.DISHES[ch-1].size(),"daily menu contains canonical available dishes")
			check(Course.daily_value(ch,day,"interval",0.0)>0 and Course.daily_value(ch,day,"patience",0.0)>0,"positive service timing")
			prior=size
	for stop in Course.NAMES.size():
		var opt := Course.options(Course.stop_for_chapter(stop+1))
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
		prepare(r,guest.dish)
		check(s.hands[0]==guest.dish,"cook first order lesson %d: %s"%[stop+1,guest.dish])
		check(r.use(0,guest.table)=="上菜","serve")
		r.tick(5.1)
		check(s.served==1,"credit sale")
		# Validate every second recipe against the installed subset too.
		for variant in range(1,Course.menu(stop+1).size() if stop in [10,11] else mini(2,Course.menu(stop+1).size())):
			var r2 := Rules.new(1,"quick",0,0,0,1,"standard",12,stop+1)
			r2.advance([Vector2i(-1,-2)])
			var dish: String = Course.menu(stop+1)[variant]
			prepare(r2,dish)
			check(r2.s.hands[0]==dish,"second variant %s"%dish)
		print("Tutorial %d %s: %s" % [stop+1,Course.NAMES[stop],str(Rules.Day.menu(s))])
	print("Tutorial course flow: %d failures"%errors)
	quit(int(errors!=0))
