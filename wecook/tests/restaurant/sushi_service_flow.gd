extends "res://tests/restaurant/lesson_service_flow.gd"
## Each fish dish uses the actual existing shared work and handoff actions.
var roll_count:=0
var plates_served:=0
func lesson_number()->int:return 5
func expected_customers()->Array:return [4,5,6]
func detail_dish()->String:return Menu.key(I.FISH_ROLL)
func validate_layout()->void:
	check(abs(r.s.stations[find_kind("board")].cell.x-r.s.stations[find_kind("rack")].cell.x)<=2,"plate rack beside fish preparation")
	check(absi(r.s.stations[find_kind("counter")].cell.x)==1 and r.s.stations[find_kind("counter")].cell.y==-3,"central prepared fish handoff")
	check(absi(r.s.stations[find_kind("stove")].cell.x)==3 and r.s.stations[find_kind("stove")].cell.y==-3,"rice cooker near assembly")
	check(absi(r.s.stations[find_kind("sink")].cell.x) in [4,5],"mirrored wash zone")
func validate_totals()->void:
	check(roll_count>0 and plates_served>0 and handoffs==15,"both fish recipes")
	print("SUSHI dishes: ",plates_served," sashimi / ",roll_count," rolls")
func meal(g:Dictionary,render_order:bool)->bool:
	var dish:=Menu.item_id(g.dish)
	var roll:=dish==I.FISH_ROLL
	var counter:=find_kind("counter")
	var fish:=[use_kind("catch"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("rack"),use_kind("board"),action("use",counter)]
	var front:=[action("order",g.table)] if g.state=="order" else []
	if roll:
		front.append_array([use_kind("rice"),use_kind("stove")])
	if not execute(fish,front):return false
	check(r.s.stations[counter].item==Menu.key(I.FISH_PLATE) and r.s.hands[0]=="","fish plated by prep cook and staged")
	handoffs+=1
	if render_order:await snap("handoff")
	var finish:=[action("use",counter)]
	if roll:finish.append_array([action("bake",find_kind("stove")),use_kind("nori"),use_kind("stove")])
	if not execute([],finish):return false
	check(r.s.hands[1]==g.dish,"shared recipe matches actual guest order")
	if roll:roll_count+=1
	else:plates_served+=1
	if render_order:await snap("roll")
	return execute([],[action("serve",g.table)])
