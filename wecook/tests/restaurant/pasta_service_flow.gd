extends "res://tests/restaurant/lesson_service_flow.gd"
var cooked:Dictionary={}
func lesson_number()->int:return 7
func expected_customers()->Array:return [4,5,6,7]
func detail_dish()->String:return Menu.key(I.MUSHROOM_PASTA_DISH)
func validate_layout()->void:
	check(r.s.layout==6 and r.s.family==7 and Rules.Layout.seats(r.s.stations).size()==4,"actual bistro, four seats")
	check(r.s.stations[find_kind("counter")].cell==Vector2i(0,-3),"central pasta exchange")
func validate_totals()->void:
	check(cooked.size()==3 and handoffs==22,"all three actual sauces served")
	print("PASTA BISTRO ",cooked)
func meal(g:Dictionary,render_order:bool)->bool:
	var dish:=Menu.item_id(g.dish)
	var source:="raw" if dish==I.BEEF_PASTA_DISH else "cap" if dish==I.MUSHROOM_PASTA_DISH else "redfruit"
	var stove:=find_kind("stove")
	var grill:=find_kind("grill")
	var pass_id:=find_kind("counter")
	var front:= [action("order",g.table)] if g.state=="order" else []
	front.append_array([use_kind(source),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),use_kind("grill")])
	if not execute([use_kind("noodles"),use_kind("stove")],front):return false
	if render_order:await snap("parallel")
	if not execute([use_kind("rack"),action("bake",stove),use_kind("stove"),action("use",pass_id)],[]):return false
	check(r.s.stations[pass_id].item==Menu.key(I.PASTA_DISH),"partial pasta plate at shared counter")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",pass_id),action("bake",grill),use_kind("grill")]):return false
	check(r.s.hands[1]==g.dish,"shared canonical sauce assembly")
	if render_order:await snap("serve")
	cooked[g.dish]=cooked.get(g.dish,0)+1
	return execute([],[action("serve",g.table)])
