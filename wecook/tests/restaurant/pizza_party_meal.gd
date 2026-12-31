extends "res://tests/restaurant/party_meal.gd"
## Real analog/authoritative requests. Guest prepares the actual three
## ingredients, stages the full tray, host bakes in the opposite oven,
## plates, serves, and returns the empty tray; guest washes.
func nth(kind:String,n:int)->int:
	for i in state().stations.size():
		if state().stations[i].kind!=kind:continue
		if n==0:return i
		n-=1
	return -1
func cook()->bool:
	var guest_side:=0 if state().stations[nth("board",0)].cell.x>0 else 1
	var host_side:=1-guest_side
	var board:=nth("board",guest_side)
	var tray:=nth("tray",guest_side)
	var exchange:=nth("counter",guest_side)
	var oven:=nth("oven",host_side)
	var rack:=nth("rack",host_side)
	var sink:=station("sink")
	var raw_tray:=Menu.key(Menu.I.BASE_7)
	var empty_tray:=Menu.key(Menu.I.TRAY_0)
	var dish:=Menu.key(Menu.I.PIZZA_DISH)
	var initial_stock:int=state().stock
	if p==1:
		for raw in ["dough","redfruit","cheese"]:
			var src:=nth(raw,guest_side)
			var chopped:=Menu.key({ "dough":Menu.I.CUT_DOUGH,"redfruit":Menu.I.CUT_TOMATO,"cheese":Menu.I.CUT_CHEESE }[raw])
			if not await use(src,func():return state().hands[p]==raw,"guest take "+raw):return false
			if not await use(board,func():return state().stations[board].item==raw,"guest place "+raw):return false
			input.working=true
			restaurant.local_action(0,"use")
			if not await wait_for(func():return state().stations[board].item==chopped,"guest chop "+raw):return false
			input.working=false
			if not await use(board,func():return state().hands[p]==chopped,"guest retrieve "+chopped):return false
			if not await use(tray,func():return state().hands[p]=="","guest adds "+chopped):return false
		if not await use(tray,func():return state().hands[p]==raw_tray,"guest take complete tray"):return false
		if not await use(exchange,func():return state().stations[exchange].item==raw_tray,"guest stage tray on new pass"):return false
		print("PIZZA MEAL guest chopped three ingredients and staged actual full tray")
		var side:int=signi(state().stations[board].cell.x)
		if not await gap(Vector2i(side*5,-3)):return false
		if not await gap(Vector2i(side*5,-2)):return false
		if not await wait_for(func():return state().served>=1 and state().stations[tray].item==empty_tray,"host serves and returns tray",85):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:
			push_error("no dirty pizza plate");return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collect dirty"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest load actual sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash plate"):return false
		input.working=false
		print("PIZZA MEAL guest washed actual plate")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(g):return g.state=="wait"),"host takes order"):return false
		if not await wait_for(func():return state().stations[exchange].item==raw_tray,"guest staged",80):return false
		if not await use(exchange,func():return state().hands[p]==raw_tray,"host retrieves actual full tray"):return false
		if not await use(oven,func():return state().stations[oven].item==raw_tray,"host loads opposite oven"):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[oven].item==Menu.key(Menu.I.HOT_PIZZA),"real baked pizza",20):return false
		if not await use(oven,func():return state().hands[p]==dish,"host plates real pizza"):return false
		if not await use(table,func():return state().hands[p]=="","host serves pizza"):return false
		var course:=preload("res://modes/restaurant/data/tutorial_course.gd")
		var recovery:=course.service_step(state())
		if recovery.get("target",-1)!=oven or not recovery.get("message","").contains("取出空烤盘"):
			push_error("real LAN spent tray guide missing: "+str(recovery));return false
		print("PIZZA LAN SPENT TRAY GUIDE actual oven=",oven," actual empty tray=",state().stations[oven].item," guide=",recovery)
		if not await use(oven,func():return state().hands[p]==empty_tray,"host collects empty tray"):return false
		if not await use(tray,func():return state().stations[tray].item==empty_tray,"host returns actual tray"):return false
		print("PIZZA MEAL host baked opposite oven, plated, served and returned tray")
		if not await wait_for(func():return state().served>=1,"payment",15):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest clean plate",40):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("pizza meal payment/plate conservation mismatch")
		return false
	print("PIZZA MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
