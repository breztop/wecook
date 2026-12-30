extends "res://tests/restaurant/lesson_service_flow.gd"
## One prep cook and one cooking/service cook, using the shared rule engine.
var regular:=0
var cheese:=0
func lesson_number()->int:return 4
func expected_customers()->Array:return [4,4,5]
func detail_dish()->String:return Menu.key(I.CHEESEBURGER_DISH)
func validate_layout()->void:
	check(r.s.stations[find_kind("counter",0)].cell.y==-3 and r.s.stations[find_kind("counter",1)].cell.y==-1,"separate ingredient and assembly handoff tables")
	check(r.s.stations[find_kind("counter",0)].cell.x==0,"central shared raw and cheese staging")
	check(absi(r.s.stations[find_kind("grill")].cell.x)==3 and r.s.stations[find_kind("grill")].cell.y==-3,"grill near handoff lane")
	check(absi(r.s.stations[find_kind("rack")].cell.x)==4,"plate rack by grill")
func validate_totals()->void:
	check(regular>0 and cheese>0 and handoffs==r.s.served+cheese,"both burger recipes and additional cheese exchanges")
	print("BURGERS: ",regular," classic / ",cheese," cheese")

func meal(g:Dictionary,render_order:bool)->bool:
	var deluxe:bool=g.dish==Menu.key(I.CHEESEBURGER_DISH)
	var prep:=find_kind("counter",0)
	var assembly:=find_kind("counter",1)
	var raw:=[use_kind("raw"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),action("use",prep)]
	if not execute(raw,[action("order",g.table)] if g.state=="order" else []):return false
	check(r.s.stations[prep].item==Menu.key(I.CUT_BEEF) and r.s.hands[0]=="","meat staged by preparation cook")
	handoffs+=1
	if not execute([],[action("use",prep),use_kind("grill")]):return false
	var chopping:=[]
	if deluxe:
		chopping=[use_kind("cheese"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),action("use",prep)]
	var cooking:=[use_kind("rack"),action("bake",find_kind("grill")),use_kind("grill"),use_kind("bun")]
	if not execute(chopping,cooking):return false
	check(r.s.hands[1]==Menu.key(I.BURGER_DISH),"canonical burger after pan and bun")
	if deluxe:
		check(r.s.stations[prep].item==Menu.key(I.CUT_CHEESE),"cheese chopped in parallel while meat cooks")
		if render_order:await snap("handoff")
		if not execute([],[action("use",assembly)]):return false
		if not execute([action("use",prep),action("use",assembly)],[]):return false
		check(r.s.stations[assembly].item==Menu.key(I.CHEESEBURGER_DISH),"canonical cheese assembly on serving counter")
		handoffs+=1
		if not execute([],[action("use",assembly)]):return false
		cheese+=1
	else:regular+=1
	check(r.s.hands[1]==g.dish,"completed order")
	if render_order:await snap("burger")
	return execute([],[action("serve",g.table)])
