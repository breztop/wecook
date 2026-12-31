extends "res://tests/restaurant/pizza_peak_guide.gd"
## Two real cooked pizzas have been removed; their now-spent trays block
## both ovens and leave both holders empty while a third customer waits.
## The rule-only scenario accelerates heating, not physical movement.
func _waiting_orders(r)->Array:
	var result:Array=[]
	for j in 1600:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.pickup if g.pickup>=0 else g.table)
		result=r.s.guests.filter(func(g):return g.state=="wait")
		if result.size()>=3 and result.map(func(g):return g.dish).has(Menu.key(I.CHICKEN_PIZZA_DISH)):break
	return result

func run():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,6)
	# Day 5 legitimately has classic and family mixed recipes.
	r.s.day=5;check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","actual final day opens")
	var waits:=_waiting_orders(r)
	check(waits.size()>=3,"three real accepted customers")
	if waits.size()<3:quit(1);return
	var plain:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.PIZZA_DISH))[0]
	var salami:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.SALAMI_PIZZA_DISH))[0]
	var chicken:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.CHICKEN_PIZZA_DISH))[0]
	var t0:=nth(r,"tray",0);var t1:=nth(r,"tray",1)
	var o0:=nth(r,"oven",0);var o1:=nth(r,"oven",1)
	fill(r,0,0,["dough","redfruit","cheese"])
	fill(r,1,1,["dough","redfruit","cheese","link"])
	r.use(0,t0);r.use(0,o0);r.use(1,t1);r.use(1,o1)
	r.cook_tick([],Menu.rules(3).bake_time+.1)
	r.use(0,nth(r,"rack",0));r.use(1,nth(r,"rack",1))
	r.use(0,o0);r.use(1,o1)
	check(r.s.hands==[plain.dish,salami.dish],"actual canonical dishes on both plates")
	check(Tutorial.service_step(r.s).get("target",-1) in [plain.table,salami.table],"live plated order has priority")
	r.use(0,plain.table);r.use(1,salami.table)
	var empty_tray:=Menu.key(I.TRAY_0)
	check(r.s.stations[o0].item==empty_tray and r.s.stations[o1].item==empty_tray,"both ovens truly spent after plating")
	check(r.s.stations[t0].item=="" and r.s.stations[t1].item=="","both holders genuinely empty")
	check(r.s.hands==["",""] and chicken.state=="wait","active third order and free hands")
	var take:=Rules.Cooking.simulate(r.s,r.s.stations[o0],"")
	var put:=Rules.Cooking.simulate(r.s,r.s.stations[t0],take.get("hand",""))
	check(take.get("hand","")==empty_tray and take.get("item","x")=="" and put.get("item","")==empty_tray and put.get("hand","x")=="","canonical take and return plans")
	var old:=Tutorial.service_step(r.s)
	print("PIZZA SPENT DUAL actual ovens=",o0,"/",o1," trays=",t0,"/",t1," pending=",chicken.dish," step=",old," HUD=",Tutorial.hint(r.s))
	guide(r,o0,"取出空烤盘")
	# One cook can keep a clean plate while the other performs recovery.
	r.use(1,nth(r,"rack",1))
	guide(r,o0,"取出空烤盘")
	r.use(0,o0);guide(r,t0,"将空烤盘放回烤盘台");r.use(0,t0)
	check(r.s.stations[o0].item=="" and r.s.stations[t0].item==empty_tray and r.s.hands[1]==Menu.key(I.PLATE),"first recovery frees actual oven and preserves teammate plate")
	guide(r,o1,"取出空烤盘")
	r.use(0,o1);guide(r,t1,"将空烤盘放回烤盘台");r.use(0,t1)
	check(r.s.stations[o1].item=="" and r.s.stations[t1].item==empty_tray,"second actual recovery")
	fill(r,0,0,["dough","redfruit","cheese","hen"])
	r.use(0,t0);r.use(0,o0)
	r.cook_tick([],Menu.rules(3).bake_time+.1)
	guide(r,o0,"用净盘取出");r.use(1,o0)
	check(r.s.hands[1]==chicken.dish and r.use(1,chicken.table)=="上菜","third real chicken order completes after recovery")
	print("PIZZA SPENT TRAY DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
