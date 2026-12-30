extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func guide(r,id:int,token:String):
	var plan:=Tutorial.service_step(r.s)
	check(plan.get("target",-2)==id and str(plan.get("message","")).contains(token),"actual guide "+str(plan)+" expected "+token)
func first_guest(r):
	for i in 400:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":
				r.use(0,g.table)
				return g
	return {}
func raw_to_pan(r,p:int,kind:String):
	r.use(p,find(r,kind));r.use(p,find(r,"board"))
	r.workers[p]=find(r,"board");Rules.Cooking.tick(r.s,r.workers,Menu.rules(1).chop_time+.1);r.workers[p]=-1
	r.use(p,find(r,"board"));r.use(p,find(r,"grill"))
	Rules.Cooking.tick(r.s,[],Menu.rules(1).cook_time+.1)
func base(r,p:int):
	r.use(p,find(r,"rice"));r.use(p,find(r,"stove"))
	Rules.Cooking.tick(r.s,[],Menu.rules(1).boil_time+.1)
	r.use(p,find(r,"rack"));r.use(p,find(r,"stove"));r.use(p,find(r,"wrap"))
func run():
	var r:=Rules.new(1,"quick",0,0,0,1,"standard",12,10)
	r.advance(Rules.Layout.SPAWNS.slice(0,1))
	var g:Dictionary=first_guest(r)
	check(g.get("dish","")==Menu.key(I.BEEF_WRAP_DISH),"actual beef order")
	if g.is_empty():quit(1);return
	var pass_id:=find(r,"counter");var pan:=find(r,"grill");var rack:=find(r,"rack")
	var pass2:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
	base(r,0);r.use(0,pass_id)
	raw_to_pan(r,0,"cap")
	r.use(0,pass_id)
	check(r.s.hands[0]==Menu.key(I.RICE_WRAP_DISH) and r.s.stations[pan].item==Menu.key(I.HOT_MUSHROOM),"actual wrong mushroom filling and neutral base")
	var wrong:=Rules.Cooking.simulate(r.s,r.s.stations[pan],r.s.hands[0])
	check(wrong.get("hand","")==Menu.key(I.MUSHROOM_WRAP_DISH) and wrong.hand!=g.dish,"shared kernel permits wrong final dish, not current order")
	guide(r,pass_id,"手中配料先放交接桌")
	r.use(0,pass_id);guide(r,rack,"配料已煎熟")
	r.use(0,rack);guide(r,pan,"先装盘暂放");r.use(0,pan)
	guide(r,pass2,"手中配料先放交接桌");r.use(0,pass2)
	check(r.s.stations[pass_id].item==Menu.key(I.RICE_WRAP_DISH) and r.s.stations[pan].item==Menu.key(I.SKILLET),"preserve neutral base and free cooked pan")
	guide(r,find(r,"raw"),"当前订单")
	raw_to_pan(r,0,"raw")
	guide(r,pass_id,"取交接桌米饭卷饼");r.use(0,pass_id)
	guide(r,pan,"组合卷饼");r.use(0,pan)
	check(r.s.hands[0]==g.dish and r.use(0,g.table)=="上菜","actual matching order served after recovery")

	var duo:=Rules.new(2,"quick",0,0,0,1,"standard",12,10)
	duo.advance(Rules.Layout.SPAWNS.slice(0,2))
	var d:Dictionary=first_guest(duo)
	# Make the two complementary dishes through real shared cooking,
	# not state injection; stage one and use the spare returned plate.
	base(duo,0);raw_to_pan(duo,1,"raw")
	duo.use(1,find(duo,"rack"));duo.use(1,find(duo,"grill"))
	check(duo.s.hands==[Menu.key(I.RICE_WRAP_DISH),Menu.key(I.BEEF_DISH)],"actual two chefs holding complementary plates")
	var exchange:=find(duo,"counter")
	guide(duo,exchange,"手中配料先放交接桌")
	duo.use(0,exchange)
	guide(duo,exchange,"组合卷饼");duo.use(1,exchange)
	var winner:=1 if duo.s.hands[1]==d.dish else 0
	check(duo.s.hands[winner]==d.dish or duo.s.stations[exchange].item==d.dish,"actual two-plate merge")
	if duo.s.stations[exchange].item==d.dish:
		duo.use(0,exchange);winner=0
	check(duo.use(winner,d.table)=="上菜","actual duo serves matching wrap")
	print("WRAP GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
