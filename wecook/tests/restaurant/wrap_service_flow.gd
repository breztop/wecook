extends "res://tests/restaurant/lesson_service_flow.gd"
var cooked:Dictionary={}
func lesson_number()->int:return 10
func expected_customers()->Array:return [4,5,6,6]
func detail_dish()->String:return Menu.key(I.CHICKEN_WRAP_DISH)
func validate_layout()->void:
	check(r.s.layout==9 and r.s.family==1 and Rules.Layout.seats(r.s.stations).size()==4,"actual market and four seats")
	check(r.s.stations[find_kind("counter")].cell==Vector2i(0,-3),"central wrap exchange")
	check(game.room.stage.current_layout==9,"distinct shared market art")
func validate_totals()->void:
	check(cooked.size()==3 and handoffs==21,"all three actual wraps, real passes")
	print("MARKET WRAP ",cooked)
func meal(g:Dictionary,render_order:bool)->bool:
	var dish:=Menu.item_id(g.dish)
	var source:="raw" if dish==I.BEEF_WRAP_DISH else "cap" if dish==I.MUSHROOM_WRAP_DISH else "hen"
	var stove:=find_kind("stove")
	var grill:=find_kind("grill")
	var pass_id:=find_kind("counter")
	var second:=find_kind("counter",1)
	var front:=[action("order",g.table)] if g.state=="order" else []
	front.append_array([use_kind(source),use_kind("board"),work_kind("board",Menu.rules(1).chop_time),use_kind("board"),action("use",second)])
	if not execute([use_kind("rice"),use_kind("stove")],front):return false
	if render_order:await snap("parallel")
	if not execute([use_kind("rack"),action("bake",stove),use_kind("stove"),use_kind("wrap"),action("use",pass_id)],[]):return false
	check(r.s.stations[pass_id].item==Menu.key(I.RICE_WRAP_DISH),"neutral rice wrap at shared pass")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",second),action("use",grill),action("use",pass_id),action("bake",grill),use_kind("grill")]):return false
	check(r.s.hands[1]==g.dish,"canonical matching wrap assembly")
	if render_order:await snap("serve")
	cooked[g.dish]=cooked.get(g.dish,0)+1
	return execute([],[action("serve",g.table)])
