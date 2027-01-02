extends "res://tests/restaurant/lesson_service_flow.gd"
var soup:bool="--soup" in OS.get_cmdline_user_args()
var cooked:Dictionary={}
var steamer_uses:Dictionary={}
func lesson_number()->int:return 12 if soup else 9
func expected_customers()->Array:return [4,5,6,7] if soup else [4,5,5,6]
func detail_dish()->String:return Menu.key(I.GRILLED_SQUID_DISH if soup else I.STEAMED_LOBSTER_DISH)
func validate_layout()->void:
	if soup:
		check(r.s.layout==11 and r.s.family==4 and Rules.Layout.seats(r.s.stations).size()==4,"soup grill venue and four seats")
		check(find_kind("soup")>=0 and find_kind("seafood_grill")>=0 and game.room.stage.current_layout==11,"actual hot fixtures and distinct stage")
		return
	check(r.s.layout==8 and r.s.family==4 and Rules.Layout.seats(r.s.stations).size()==4,"actual harbour and four seats")
	check(r.s.stations.filter(func(m):return m.kind=="steam").size()==2,"two actual steamers")
	check(r.s.stations[find_kind("counter")].cell==Vector2i(0,-3),"central seafood exchange")
	check(game.room.stage.current_layout==8,"distinct shared harbour art")
func validate_totals()->void:
	if soup:
		check(cooked.size()==3 and handoffs==22 and steamer_uses.size()==2,"three recipes through independent soup and grill")
		print("SOUP & GRILL ",cooked," appliances ",steamer_uses)
		return
	check(cooked.size()==2 and handoffs==20 and steamer_uses.size()==2,"both seafood recipes and actual both steamers")
	print("SEAFOOD HARBOUR ",cooked," steamer uses=",steamer_uses)
func meal(g:Dictionary,render_order:bool)->bool:
	if soup:return await soup_meal(g,render_order)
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

func soup_meal(g:Dictionary,render_order:bool)->bool:
	var id:=Menu.item_id(g.dish)
	var is_clam:=id==I.CLAM_SOUP_DISH
	var squid:=id==I.GRILLED_SQUID_DISH
	var machine:=find_kind("soup" if is_clam else "seafood_grill")
	var pass_id:=find_kind("counter")
	var prep:=[use_kind("dirty_clam" if is_clam else "squid_raw" if squid else "scallop_raw")]
	if is_clam:prep.append_array([use_kind("rinse"),work_kind("rinse",Menu.State.FoodRules.RINSE_TIME),use_kind("rinse")])
	if squid:prep.append_array([use_kind("board"),work_kind("board",Menu.rules(4).chop_time),use_kind("board")])
	prep.append(action("use",pass_id))
	var order:Array=[action("order",g.table)] if g.state=="order" else []
	if not execute(prep,order):return false
	check(r.s.stations[pass_id].item==Menu.key(I.CLAM_RAW if is_clam else I.CUT_SQUID if squid else I.SCALLOP_RAW),"real seafood handoff")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",pass_id),action("use",machine)]):return false
	if render_order:await snap("heat")
	if not execute([],[use_kind("rack"),action("bake",machine),action("use",machine)]):return false
	check(r.s.hands[1]==g.dish,"actual plated soup or grilled dish")
	steamer_uses[machine]=steamer_uses.get(machine,0)+1
	if render_order:await snap("serve")
	cooked[g.dish]=cooked.get(g.dish,0)+1
	return execute([],[action("serve",g.table)])
