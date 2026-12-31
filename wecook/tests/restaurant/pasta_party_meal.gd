extends "res://tests/restaurant/party_meal.gd"
## Actual analog/authoritative requests: host boils and plates pasta,
## uses the relocated second pass; guest cuts tomato, cooks sauce,
## combines and serves; host washes the returned plate.
func cook()->bool:
	var noodles:=station("noodles")
	var stove:=station("stove")
	var rack:=station("rack")
	var tomato:=station("redfruit")
	var board:=station("board")
	var grill:=station("grill")
	var sink:=station("sink")
	var topping_pass:=station("counter")
	var exchange:int=state().stations.find(state().stations.filter(func(m):return m.kind=="counter")[1])
	var cut:=Menu.key(Menu.I.CUT_TOMATO)
	var pasta:=Menu.key(Menu.I.PASTA_DISH)
	var dish:=Menu.key(Menu.I.TOMATO_PASTA_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(tomato,func():return state().hands[p]=="redfruit","guest take tomato"):return false
		if not await use(board,func():return state().stations[board].item=="redfruit","guest place tomato"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==cut,"guest work/chop tomato"):return false
		input.working=false
		if not await use(board,func():return state().hands[p]==cut,"guest retrieve chopped tomato"):return false
		if not await use(topping_pass,func():return state().stations[topping_pass].item==cut and state().hands[p]=="","guest stages chopped tomato"):return false
		print("PASTA MEAL guest staged chopped tomato")
		if not await wait_for(func():return state().stations[exchange].item==pasta,"host stages pasta",55):return false
		if not await use(topping_pass,func():return state().hands[p]==cut and state().stations[topping_pass].item=="","guest retrieves staged chopped tomato"):return false
		print("PASTA MEAL guest recovered staged chopped tomato")
		if not await use(grill,func():return Menu.item_id(state().stations[grill].item) in [Menu.I.CUT_TOMATO,Menu.I.PAN_TOMATO],"guest loads pan"):return false
		if not await use(exchange,func():return state().hands[p]==pasta,"guest retrieves pasta from new second pass"):return false
		if not await wait_for(func():return state().stations[grill].item==Menu.key(Menu.I.HOT_TOMATO),"actual cooked tomato",18):return false
		if not await use(grill,func():return state().hands[p]==dish,"guest combines real pasta and sauce"):return false
		var g=state().guests.filter(func(v):return v.state=="wait" and v.dish==dish)[0]
		var table:int=g.table
		if not await use(table,func():return state().hands[p]=="","guest serves pasta"):return false
		print("PASTA MEAL guest combined and served")
		if not await approach(grill):return false
		if not await wait_for(func():return state().served>=1 and state().stock==initial_stock,"host washes",40):return false
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",25):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(v):return v.state=="wait"),"host takes order"):return false
		if not await use(noodles,func():return state().hands[p]=="noodles","host take pasta"):return false
		if not await use(stove,func():return state().stations[stove].item==Menu.key(Menu.I.PASTA_RAW),"host boils pasta"):return false
		if "--interrupted-heat" in OS.get_cmdline_user_args():
			var raw:=Menu.key(Menu.I.PASTA_RAW)
			var guide:=preload("res://modes/restaurant/data/tutorial_course.gd").PastaLesson
			if not await use(stove,func():return state().hands[p]==raw and state().stations[stove].item=="","host lifts partially heated pasta"):return false
			var heat:float=state().hand_heat[p]
			if guide.step(state()).get("target",-1)!=stove:
				push_error("host partial pot hint missing");return false
			if not await use(exchange,func():return state().stations[exchange].item==raw and state().hands[p]=="","host stages raw pasta pot"):return false
			if guide.step(state()).get("target",-1)!=exchange or not is_equal_approx(state().stations[exchange].time,heat):
				push_error("host staged raw pot hint/heat missing");return false
			if not await use(exchange,func():return state().hands[p]==raw and state().stations[exchange].item=="","host collects preserved pot"):return false
			if not await use(stove,func():return state().stations[stove].item==raw and state().hands[p]=="","host reinstalls pasta pot"):return false
			print("PASTA LAN INTERRUPTED restored actual pot at ",heat,"s")
		if not await use(rack,func():return state().hands[p]=="plate","host take clean plate"):return false
		if not await wait_for(func():return state().stations[stove].item==Menu.key(Menu.I.PASTA_READY),"actual pasta cooked",22):return false
		if not await use(stove,func():return state().hands[p]==pasta,"host plates real pasta"):return false
		if not await use(exchange,func():return state().stations[exchange].item==pasta,"host stages in new second pass"):return false
		print("PASTA MEAL host boiled plated and staged real pasta")
		if not await approach(sink):return false
		if not await wait_for(func():return state().served>=1,"guest serves",45):return false
		if not await use(table,func():return state().hands[p]=="dirty","host collects dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","host loads sink"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"host washes real plate"):return false
		input.working=false
		print("PASTA MEAL host washed")
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("pasta meal payment/plate conservation mismatch")
		return false
	print("PASTA MEAL RESULT served=%d stock=%d income=%d"%[state().served,state().stock,state().income])
	return true
