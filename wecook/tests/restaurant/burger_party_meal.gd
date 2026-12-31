extends "res://tests/restaurant/party_meal.gd"
## Same real analog input and authoritative request path as the existing
## LAN salad replay, adapted to actual burger handoff and return.
func cook()->bool:
	var beef:=station("raw")
	var board:=station("board")
	var rack:=station("rack")
	var grill:=station("grill")
	var bun:=station("bun")
	var sink:=station("sink")
	var exchange:=station("counter")
	var cut:=Menu.key(Menu.I.CUT_BEEF)
	var hot:=Menu.key(Menu.I.HOT_BEEF)
	var dish:=Menu.key(Menu.I.BURGER_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(beef,func():return state().hands[p]=="raw","guest take beef"):return false
		if not await use(board,func():return state().stations[board].item=="raw","guest place beef"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==cut,"guest cut beef"):return false
		input.working=false
		if not await use(board,func():return state().hands[p]==cut,"guest collect chopped beef"):return false
		if not await use(exchange,func():return state().stations[exchange].item==cut,"guest stage cut beef"):return false
		print("BURGER MEAL guest chopped and staged via network")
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
		print("BURGER MEAL guest washed via network")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(g):return g.state=="wait"),"host take order"):return false
		if not await wait_for(func():return state().stations[exchange].item==cut,"guest staged",40):return false
		if not await use(exchange,func():return state().hands[p]==cut,"host retrieves staged beef"):return false
		if not await use(grill,func():return Menu.item_id(state().stations[grill].item) in [Menu.I.CUT_BEEF,Menu.I.PAN_BEEF],"host loads grill"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[grill].item==hot,"real batch ready",15):return false
		if not await use(grill,func():return state().hands[p]==Menu.key(Menu.I.BEEF_DISH),"host plate actual beef"):return false
		if not await use(bun,func():return state().hands[p]==dish,"host adds bun"):return false
		if not await use(table,func():return state().hands[p]=="","host serves burger"):return false
		print("BURGER MEAL host loaded, plated and served")
		if not await wait_for(func():return state().served>=1,"payment",12):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest clean plate",32):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("burger meal payment/plate conservation mismatch")
		return false
	print("BURGER MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
