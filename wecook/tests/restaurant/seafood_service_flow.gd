extends "res://tests/restaurant/lesson_service_flow.gd"
var cooked:Dictionary={}
var steamer_uses:Dictionary={}
func lesson_number()->int:return 9
func expected_customers()->Array:return [4,5,5,6]
func detail_dish()->String:return Menu.key(I.STEAMED_LOBSTER_DISH)
func validate_layout()->void:
	check(r.s.layout==8 and r.s.family==4 and Rules.Layout.seats(r.s.stations).size()==4,"actual harbour and four seats")
	check(r.s.stations.filter(func(m):return m.kind=="steam").size()==2,"two actual steamers")
	check(r.s.stations[find_kind("counter")].cell==Vector2i(0,-3),"central seafood exchange")
	check(game.room.stage.current_layout==8,"distinct shared harbour art")
func validate_totals()->void:
	check(cooked.size()==2 and handoffs==20 and steamer_uses.size()==2,"both seafood recipes and actual both steamers")
	print("SEAFOOD HARBOUR ",cooked," steamer uses=",steamer_uses)
func meal(g:Dictionary,render_order:bool)->bool:
	var crab:bool=g.dish==Menu.key(I.STEAMED_CRAB_DISH)
	var rinse:=find_kind("rinse")
	var pass_id:=find_kind("counter")
	var side:=handoffs%2
	var steam:=find_kind("steam",side)
	var prep:=[use_kind("dirty_crab" if crab else "dirty_lobster"),use_kind("rinse"),action("work",rinse,Menu.State.FoodRules.RINSE_TIME+DT),use_kind("rinse")]
	if crab:prep.append_array([use_kind("board"),work_kind("board",Menu.rules(4).chop_time),use_kind("board")])
	prep.append(action("use",pass_id))
	var order: Array=[action("order",g.table)] if g.state=="order" else []
	if not execute(prep,order):return false
	check(r.s.stations[pass_id].item==Menu.key(I.CUT_CRAB if crab else I.LOBSTER_RAW),"actual rinsed/chopped seafood handoff")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",pass_id),action("use",steam)]):return false
	if render_order:await snap("steam")
	if not execute([],[use_kind("rack"),action("bake",steam),action("use",steam)]):return false
	check(r.s.hands[1]==g.dish,"actual plated dish matches order")
	steamer_uses[side]=steamer_uses.get(side,0)+1
	if render_order:await snap("serve")
	cooked[g.dish]=cooked.get(g.dish,0)+1
	return execute([],[action("serve",g.table)])
