extends "res://tests/restaurant/party_meal.gd"
## Same real analog input and authoritative request path as the existing
## LAN salad replay, adapted to actual fryer handoff and return.
func cook()->bool:
	var potato:=station("potato")
	var board:=station("board")
	var rack:=station("rack")
	var fryer:=station("fryer")
	var sink:=station("sink")
	var exchange:=station("counter")
	var cut:=Menu.key(Menu.I.CUT_POTATO)
	var hot:=Menu.key(Menu.I.HOT_POTATO)
	var dish:=Menu.key(Menu.I.FRIES_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(potato,func():return state().hands[p]=="potato","guest take potato"):return false
		if not await use(board,func():return state().stations[board].item=="potato","guest place potato"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==cut,"guest cut potato"):return false
		input.working=false
		if not await use(board,func():return state().hands[p]==cut,"guest collect chopped potato"):return false
		if not await use(exchange,func():return state().stations[exchange].item==cut,"guest stage cut potato"):return false
		print("FRY MEAL guest chopped and staged via network")
		var board_cell:Vector2i=state().stations[board].cell
		if not await gap(Vector2i(signi(board_cell.x)*4,-2)):return false
		if not await wait_for(func():return state().served>=1,"host serves",50):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collect dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest load actual new sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash actual new sink"):return false
		input.working=false
		print("FRY MEAL guest washed via network")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(g):return g.state=="wait"),"host take order"):return false
		if not await wait_for(func():return state().stations[exchange].item==cut,"guest staged",40):return false
		if not await use(exchange,func():return state().hands[p]==cut,"host retrieves staged potato"):return false
		if not await use(fryer,func():return state().stations[fryer].item==cut,"host loads fryer"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[fryer].item==hot,"real batch ready",15):return false
		if not await use(fryer,func():return state().hands[p]==dish,"host plate actual fries"):return false
		if not await use(table,func():return state().hands[p]=="","host serves fries"):return false
		print("FRY MEAL host loaded, plated and served")
		if not await wait_for(func():return state().served>=1,"payment",12):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest clean plate",32):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("fries meal payment/plate conservation mismatch")
		return false
	print("FRY MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
