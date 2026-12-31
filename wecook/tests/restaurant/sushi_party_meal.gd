extends "res://tests/restaurant/party_meal.gd"
## Same real analog input and authoritative request path as the existing
## LAN salad replay, adapted to actual sashimi handoff and return.
func cook()->bool:
	var fish:=station("catch")
	var board:=station("board")
	var rack:=station("rack")
	var sink:=station("sink")
	var exchange: int=state().stations.find(state().stations.filter(func(m):return m.kind=="counter")[1])
	var cut:=Menu.key(Menu.I.CUT_FISH)
	var dish:=Menu.key(Menu.I.FISH_PLATE)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(fish,func():return state().hands[p]=="catch","guest take fish"):return false
		if not await use(board,func():return state().stations[board].item=="catch","guest place fish"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==cut,"guest cut fish"):return false
		input.working=false
		if not await use(rack,func():return state().hands[p]=="plate","guest take plate"):return false
		if not await use(board,func():return state().hands[p]==dish,"guest plate chopped fish"):return false
		if not await use(exchange,func():return state().stations[exchange].item==dish,"guest stage sashimi on new pass"):return false
		print("SUSHI MEAL guest chopped, plated and staged via network")
		var board_cell:Vector2i=state().stations[board].cell
		if not await gap(Vector2i(signi(board_cell.x)*4,-2)):return false
		if not await wait_for(func():return state().served>=1,"host serves",50):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collect dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest load actual sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash actual sink"):return false
		input.working=false
		print("SUSHI MEAL guest washed via network")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(g):return g.state=="wait"),"host take order"):return false
		if not await wait_for(func():return state().stations[exchange].item==dish,"guest staged",40):return false
		if not await use(exchange,func():return state().hands[p]==dish,"host retrieves sashimi from new pass"):return false
		if not await use(table,func():return state().hands[p]=="","host serves sashimi"):return false
		print("SUSHI MEAL host retrieved and served")
		if not await wait_for(func():return state().served>=1,"payment",12):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest clean plate",32):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("sashimi meal payment/plate conservation mismatch")
		return false
	print("SUSHI MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
