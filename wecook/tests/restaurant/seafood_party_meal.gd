extends "res://tests/restaurant/party_meal.gd"
## Continuous real analog input and authority: guest catches, rinses and
## chops crab, stages on the central pass; host steams, plates, serves;
## guest collects the dirty plate and washes it in the separate sink.
func cook()->bool:
	var soup:bool=state().chapter==12
	var crab:=station("dirty_clam" if soup else "dirty_crab")
	var rinse:=station("rinse")
	var board:=station("board")
	var steam:=station("soup" if soup else "steam")
	var rack:=station("rack")
	var sink:=station("sink")
	var exchange:=station("counter")
	var dirty:=Menu.key(Menu.I.DIRTY_CLAM if soup else Menu.I.DIRTY_CRAB)
	var clean:=Menu.key(Menu.I.CLAM_RAW if soup else Menu.I.CRAB)
	var cut:=Menu.key(Menu.I.CLAM_RAW if soup else Menu.I.CUT_CRAB)
	var dish:=Menu.key(Menu.I.CLAM_SOUP_DISH if soup else Menu.I.STEAMED_CRAB_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(crab,func():return state().hands[p]==dirty,"guest catches dirty crab"):return false
		if not await use(rinse,func():return state().stations[rinse].item==dirty,"guest loads rinse station"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[rinse].item==clean,"actual rinse"):return false
		input.working=false
		if not await use(rinse,func():return state().hands[p]==clean,"guest takes clean crab"):return false
		if not soup:
			if not await use(board,func():return state().stations[board].item==clean,"guest loads chopping board"):return false
			input.working=true
			restaurant.local_action(0,"use")
			if not await wait_for(func():return state().stations[board].item==cut,"actual chop"):return false
			input.working=false
			if not await use(board,func():return state().hands[p]==cut,"guest retrieves cut crab"):return false
		if not await use(exchange,func():return state().stations[exchange].item==cut,"guest stages actual prepared crab"):return false
		print("SEAFOOD MEAL guest prepared real seafood, staged central pass")
		if not await approach(crab):return false
		if not await wait_for(func():return state().served>=1,"host serves",55):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:
			push_error("no dirty seafood plate");return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collects dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest loads separate plate sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash actual plate"):return false
		input.working=false
		print("SEAFOOD MEAL guest washed")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(v):return v.state=="wait"),"host takes order"):return false
		if not await wait_for(func():return state().stations[exchange].item==cut,"guest stages crab",65):return false
		if not await use(exchange,func():return state().hands[p]==cut,"host takes prepared crab"):return false
		if not await use(steam,func():return state().stations[steam].item==cut,"host loads actual steamer"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[steam].item==Menu.key(Menu.I.HOT_CLAM_SOUP if soup else Menu.I.HOT_STEAMED_CRAB),"real crab steamed",20):return false
		if not await use(steam,func():return state().hands[p]==dish,"host plates actual crab"):return false
		if not await use(table,func():return state().hands[p]=="","host serves crab"):return false
		print("SEAFOOD MEAL host heated, plated and served")
		if not await approach(steam):return false
		if not await wait_for(func():return state().served>=1,"payment",15):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest wash",35):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("seafood meal payment/plate conservation mismatch")
		return false
	print("SEAFOOD MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
