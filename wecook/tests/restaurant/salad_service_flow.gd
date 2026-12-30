extends "res://tests/restaurant/lesson_service_flow.gd"
## Shared salad recipe progression; prep and front-house use two normal counters.
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var basic:=0
var tomato:=0
func lesson_number()->int:return 2
func expected_customers()->Array:return [3,3,4]
func detail_dish()->String:return Menu.key(I.TOMATO_SALAD_DISH)

func validate_layout()->void:
	var board:Vector2i=r.s.stations[find_kind("board")].cell
	var rack:Vector2i=r.s.stations[find_kind("rack")].cell
	check(absi(rack.x-board.x)==2 and rack.y==board.y,"plate rack near chopping and assembly")
	check(absi(r.s.stations[find_kind("sink")].cell.x)<=2,"sink near guest return route")
	check(r.s.stations[find_kind("counter",0)].cell.y==-4 and r.s.stations[find_kind("counter",1)].cell.y==-1,"prep and service staging")

func validate_totals()->void:
	check(basic>0 and tomato>0 and basic+tomato==10,"both actual salads")
	check(handoffs==r.s.served+tomato,"each dish staged; extra tomato exchanges")
	print("SALADS: ", basic," lettuce / ",tomato," tomato")

func meal(g:Dictionary,render_order:bool)->bool:
	var deluxe:bool=g.dish==Menu.key(I.TOMATO_SALAD_DISH)
	var prep:=find_kind("counter",0)
	var serving:=find_kind("counter",1)
	var ready:=[use_kind("lettuce"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("rack"),use_kind("board"),action("use",prep)]
	if not execute(ready,[action("order",g.table)] if g.state=="order" else []):return false
	check(r.s.stations[prep].item==Menu.key(I.SALAD_DISH),"lettuce salad staged by prep cook")
	handoffs+=1
	if render_order:await snap("handoff")
	if deluxe:
		check(Tutorial.hint(r.s,false).contains("取番茄"),"actual staged starter salad guidance")
		# Player one cuts tomato while the partner collects the basic salad.
		var topping:=[use_kind("redfruit"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),action("use",serving)]
		if not execute(topping,[action("use",prep)]):return false
		check(r.s.stations[serving].item==Menu.key(I.CUT_TOMATO),"shared cut tomato staged")
		check(Tutorial.hint(r.s,false).contains("组合"),"actual compatible assembly guidance")
		if render_order:await snap("combine")
		if not execute([action("walk",find_kind("board"))],[action("use",serving)]):return false
		check(positions[0]!=positions[1],"clear service counter after handoff")
		handoffs+=1
		tomato+=1
	else:
		if not execute([],[action("use",prep)]):return false
		basic+=1
	check(r.s.hands[1]==g.dish,"canonical completed salad matches guest")
	if render_order:await snap("salad")
	return execute([],[action("serve",g.table)])
