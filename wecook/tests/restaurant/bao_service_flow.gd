extends "res://tests/restaurant/lesson_service_flow.gd"
var cooked:Dictionary={}
var parallel_proof:=0
func lesson_number()->int:return 8
func expected_customers()->Array:return [3,4,5,6]
func detail_dish()->String:return Menu.key(I.PORK_BAO_DISH)
func validate_layout()->void:
	check(r.s.layout==7 and r.s.family==10 and Rules.Layout.seats(r.s.stations).size()==4,"actual courtyard and four guest tables")
	check(r.s.stations[find_kind("counter")].cell==Vector2i(0,-3),"central bun exchange")
	check(game.room.stage.current_layout==7,"distinct shared courtyard art")
func validate_totals()->void:
	check(cooked.size()==2 and handoffs==18 and parallel_proof>0,"both bun recipes, real handoffs and filling prep")
	print("BAO COURTYARD ",cooked," parallel filling=",parallel_proof)
func meal(g:Dictionary,render_order:bool)->bool:
	var pork:bool=g.dish==Menu.key(I.PORK_BAO_DISH)
	var proof:=find_kind("bao_proof")
	var form:=find_kind("bao_form")
	var steam:=find_kind("steam")
	var pass_id:=find_kind("counter")
	var filling:=find_kind("counter",1)
	var orders: Array=[action("order",g.table)] if g.state=="order" else []
	if not execute([use_kind("flour"),use_kind("bao_mix"),work_kind("bao_mix",Menu.rules(r.s.family).mix_time),use_kind("bao_mix"),use_kind("bao_proof")],orders):return false
	if pork:
		if render_order:await snap("proof")
		var filling_prep:=[use_kind("pork"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),action("use",filling)]
		if not execute([action("bake",proof),use_kind("bao_proof"),use_kind("bao_roll"),work_kind("bao_roll",Menu.State.BAO_ROLL_TIME),use_kind("bao_roll"),use_kind("bao_form")],filling_prep):return false
		check(r.s.stations[filling].item==Menu.key(I.CUT_PORK),"real chopped pork staged while proofing")
		parallel_proof+=1
		if not execute([],[action("use",filling),use_kind("bao_form")]):return false
	else:
		if not execute([action("bake",proof),use_kind("bao_proof"),use_kind("bao_form")],[]):return false
	if not execute([work_kind("bao_form",Menu.State.BAO_FORM_TIME),use_kind("bao_form"),action("use",pass_id)],[]):return false
	check(r.s.stations[pass_id].item==Menu.key(I.RAW_PORK_BAO if pork else I.RAW_MANTOU),"actual formed bun on central pass")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",pass_id),use_kind("steam")]):return false
	if render_order:await snap("steam")
	if not execute([],[use_kind("rack"),action("bake",steam),use_kind("steam")]):return false
	check(r.s.hands[1]==g.dish,"real plated steamed dish")
	if render_order:await snap("serve")
	cooked[g.dish]=cooked.get(g.dish,0)+1
	return execute([],[action("serve",g.table)])
