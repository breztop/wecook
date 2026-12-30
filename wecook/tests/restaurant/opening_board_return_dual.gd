extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func scenario(held:String):
	var r:=Rules.new(2,"quick")
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var guest:Dictionary={}
	for i in 500:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":guest=g;break
		if not guest.is_empty():break
	check(not guest.is_empty(),"actual seated guest")
	if guest.is_empty():return
	r.use(0,guest.table)
	var board:=find(r,"board");var lettuce:=find(r,"lettuce");var rack:=find(r,"rack")
	var raw:=Menu.key(I.LETTUCE);var cut:=Menu.key(I.CUT_LETTUCE)
	var counters:Array=[]
	for i in r.s.stations.size():
		if r.s.stations[i].kind=="counter":counters.append(i)
	for id in counters:r.use(0,lettuce);r.use(0,id)
	r.use(1,lettuce);r.use(1,board)
	r.workers[1]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(2).chop_time+.1);r.workers[1]=-1
	r.use(1,board);r.use(0,rack if held=="plate" else lettuce)
	check(r.s.hands==[held,cut] and r.s.stations[board].item=="","actual two held ingredients and empty board")
	check(counters.all(func(id):return r.s.stations[id].item==raw and Rules.Cooking.simulate(r.s,r.s.stations[id],cut).is_empty()),"all counters actually blocked")
	var plan:=Tutorial.service_step(r.s)
	check(plan.get("target",-1)==board and str(plan.get("message","")).contains("放回砧板"),"guide prefers legal cut return, not raw or rack detour")
	r.use(1,board)
	check(r.s.hands[1]=="" and r.s.stations[board].item==cut,"actual cut return")
	var chef:=0 if held=="plate" else 1
	if held!="plate":r.use(chef,rack)
	r.use(chef,board)
	check(r.s.hands[chef]==Menu.key(I.SALAD_DISH),"actual salad via shared board")
	check(r.use(chef,guest.table)=="上菜","actual cooperative serve")
	for i in 200:
		r.tick(.1)
		if r.s.stations[guest.table].item=="dirty":break
	r.use(chef,guest.table);var sink:=find(r,"sink");r.use(chef,sink)
	r.workers[chef]=sink;Rules.Cooking.tick(r.s,r.workers,Menu.rules(2).wash_time+.1);r.workers[chef]=-1
	check(r.s.stock==4 and r.s.hands[chef]=="","actual plate conservation")
func run():
	scenario("plate")
	scenario("lettuce")
	print("OPENING BOARD RETURN DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
