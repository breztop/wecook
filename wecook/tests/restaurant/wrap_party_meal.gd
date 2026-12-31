extends "res://tests/restaurant/party_meal.gd"
## Continuous actual analog input and host authority. Guest chops beef and
## stages it; host boils rice, plates and adds the wrap; central handoff;
## guest cooks the beef and serves, host recovers and washes the plate.
func cook()->bool:
	var rice:=station("rice")
	var stove:=station("stove")
	var rack:=station("rack")
	var wrap:=station("wrap")
	var raw:=station("raw")
	var board:=station("board")
	var grill:=station("grill")
	var sink:=station("sink")
	var exchange:=station("counter")
	var prep_pass:int=state().stations.find(state().stations.filter(func(m):return m.kind=="counter")[1])
	var cut:=Menu.key(Menu.I.CUT_BEEF)
	var base:=Menu.key(Menu.I.RICE_WRAP_DISH)
	var dish:=Menu.key(Menu.I.BEEF_WRAP_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(raw,func():return state().hands[p]=="raw","guest takes beef"):return false
		if not await use(board,func():return state().stations[board].item=="raw","guest loads board"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==cut,"guest chops beef"):return false
		input.working=false
		if not await use(board,func():return state().hands[p]==cut,"guest takes cut beef"):return false
		if not await use(prep_pass,func():return state().stations[prep_pass].item==cut and state().hands[p]=="","guest stages beef"):return false
		print("WRAP MEAL guest chopped and staged real beef")
		if not await wait_for(func():return state().stations[exchange].item==base,"host stages rice wrap",65):return false
		if not await use(prep_pass,func():return state().hands[p]==cut,"guest retrieves prepared beef"):return false
		if not await use(grill,func():return state().stations[grill].item==Menu.key(Menu.I.PAN_BEEF),"guest loads real pan"):return false
		if not await use(exchange,func():return state().hands[p]==base,"guest takes rice wrap from pass"):return false
		if not await wait_for(func():return state().stations[grill].item==Menu.key(Menu.I.HOT_BEEF),"actual beef cooked",20):return false
		if not await use(grill,func():return state().hands[p]==dish,"guest assembles actual beef wrap"):return false
		var g=state().guests.filter(func(v):return v.state=="wait" and v.dish==dish)[0]
		if not await use(g.table,func():return state().hands[p]=="","guest serves wrap"):return false
		print("WRAP MEAL guest cooked, assembled and served")
		if not await approach(grill):return false
		if not await wait_for(func():return state().served>=1 and state().stock==initial_stock,"host washed",45):return false
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var guest=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=guest.table
		if not await use(table,func():return state().guests.any(func(v):return v.state=="wait"),"host takes order"):return false
		if not await use(rice,func():return state().hands[p]=="rice","host takes rice"):return false
		if not await use(stove,func():return state().stations[stove].item==Menu.key(Menu.I.POT_RAW),"host loads rice pot"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host takes clean plate"):return false
		if not await wait_for(func():return state().stations[stove].item==Menu.key(Menu.I.POT_READY),"real rice cooked",22):return false
		if not await use(stove,func():return state().hands[p]==Menu.key(Menu.I.RICE_PLATE),"host plates rice"):return false
		if not await use(wrap,func():return state().hands[p]==base,"host adds wrap"):return false
		if not await use(exchange,func():return state().stations[exchange].item==base,"host stages neutral wrap"):return false
		print("WRAP MEAL host boiled rice, plated and staged actual rice wrap")
		if not await approach(sink):return false
		if not await wait_for(func():return state().served>=1,"guest served",55):return false
		if not await use(table,func():return state().hands[p]=="dirty","host collects dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","host loads sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"host washes real plate"):return false
		input.working=false
		print("WRAP MEAL host washed")
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("wrap meal payment/plate conservation mismatch");return false
	print("WRAP MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
