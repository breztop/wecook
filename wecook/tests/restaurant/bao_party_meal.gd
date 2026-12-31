extends "res://tests/restaurant/party_meal.gd"
## Actual analog/authoritative mantou preparation. Guest uses the
## canonical mixer, automatic proof and hold-to-form stations, stages
## on the new second pass. Host steams, plates, serves; guest washes.
func cook()->bool:
	var flour:=station("flour")
	var mix:=station("bao_mix")
	var proof:=station("bao_proof")
	var form:=station("bao_form")
	var steam:=station("steam")
	var rack:=station("rack")
	var sink:=station("sink")
	var exchange:int=state().stations.find(state().stations.filter(func(m):return m.kind=="counter")[1])
	var kneaded:=Menu.key(Menu.I.BAO_KNEADED)
	var proofed:=Menu.key(Menu.I.BAO_PROOFED)
	var raw:=Menu.key(Menu.I.RAW_MANTOU)
	var dish:=Menu.key(Menu.I.MANTOU_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(flour,func():return state().hands[p]=="flour","guest take flour"):return false
		if not await use(mix,func():return state().stations[mix].item=="flour","guest loads mixer"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[mix].item==kneaded,"real knead",22):return false
		input.working=false
		if not await use(mix,func():return state().hands[p]==kneaded,"guest takes kneaded dough"):return false
		if not await use(proof,func():return state().stations[proof].item==kneaded,"guest loads proof rack"):return false
		if not await wait_for(func():return state().stations[proof].item==proofed,"real automatic proof",15):return false
		if not await use(proof,func():return state().hands[p]==proofed,"guest retrieves proofed dough"):return false
		if not await use(form,func():return state().stations[form].item==proofed,"guest loads mantou form"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[form].item==raw and state().stations[form].time>=Menu.State.BAO_FORM_TIME,"actual hold-to-form",15):return false
		input.working=false
		if not await use(form,func():return state().hands[p]==raw,"guest retrieves formed mantou"):return false
		if not await use(exchange,func():return state().stations[exchange].item==raw,"guest stages actual mantou at new pass"):return false
		print("BAO MEAL guest kneaded, proofed and formed real mantou, staged second pass")
		if not await approach(proof):return false
		if not await wait_for(func():return state().served>=1,"host serves",50):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:
			push_error("no dirty mantou plate");return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collects dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest loads actual sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash actual plate"):return false
		input.working=false
		print("BAO MEAL guest washed")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(v):return v.state=="wait"),"host takes order"):return false
		if not await wait_for(func():return state().stations[exchange].item==raw,"guest stages formed mantou",70):return false
		if not await use(exchange,func():return state().hands[p]==raw,"host takes formed mantou from new pass"):return false
		if not await use(steam,func():return state().stations[steam].item==raw,"host loads steamer"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[steam].item==Menu.key(Menu.I.HOT_MANTOU),"real steamer cooked",25):return false
		if not await use(steam,func():return state().hands[p]==dish,"host plates actual mantou"):return false
		if not await use(table,func():return state().hands[p]=="","host serves mantou"):return false
		print("BAO MEAL host steamed, plated and served")
		if not await approach(steam):return false
		if not await wait_for(func():return state().served>=1,"payment",15):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest wash",35):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("bao meal payment/plate conservation mismatch")
		return false
	print("BAO MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
