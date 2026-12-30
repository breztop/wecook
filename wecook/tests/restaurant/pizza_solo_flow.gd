extends "res://tests/restaurant/finale_service_flow.gd"
## Deterministic single-chef grid-budget replay through the same menu,
## station and customer rules. No direct food or customer state injection.
func make_pizza(_p: int,g: Dictionary) -> Array:
	var a := []
	var target: int = g.pickup if g.pickup >= 0 else g.table
	var p:int=0 if r.s.stations[target].cell.x<0 else 1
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

func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,6)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,6):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		check(r.advance(spawn)=="开始营业","open")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 7000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
		total_time+=r.s.elapsed
		print("SOLO PIZZA ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed," phase=",r.s.phase)
		check(r.s.phase==("won" if day==5 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		check(r.s.accounted_day==day and r.s.stock<=r.s.plates,"one daily ledger and conserved plates")
		for g in r.s.guests:
			all_types[g.type]=true;all_dishes[g.dish]=true
		if failures>0:break
	check(r.s.served==33 and r.s.missed==0,"full solo course")
	check(all_dishes.size()==3 and all_types.has("外带") and all_types.has("家庭") and all_types.has("预约"),"all three pizzas and advanced guests")
	print("SOLO PIZZA ",checks," checks ",failures," failures, ",total_time,"s")
	quit(int(failures>0))
