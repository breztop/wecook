extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func nth(r,kind:String,n:int)->int:
	for i in r.s.stations.size():
		if r.s.stations[i].kind!=kind:continue
		if n==0:return i
		n-=1
	return -1
func chop(r,p:int,side:int,raw:String):
	r.use(p,nth(r,raw,side if raw in ["dough","redfruit","cheese"] else 0))
	var board:=nth(r,"board",side)
	r.use(p,board);r.workers[p]=board
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(3).chop_time+.01);r.workers[p]=-1
	r.use(p,board)
func fill(r,p:int,side:int,ingredients:Array):
	for raw in ingredients:
		chop(r,p,side,raw);r.use(p,nth(r,"tray",side))
func guide(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"actual guide "+str(step)+" target "+str(id)+" token "+token)
func _staged_raw_demand():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,6)
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","dual real first day opens")
	var first:Dictionary={}
	var second:Dictionary={}
	for n in 1500:
		r.tick(.1)
		for g in r.s.guests:
			if g.state!="order":continue
			if first.is_empty():
				first=g;r.use(0,g.table)
			else:second=g;break
		if not second.is_empty():break
	check(not first.is_empty() and not second.is_empty(),"one actual waiting, one actual seated unaccepted")
	if first.is_empty() or second.is_empty():return
	var t0:=nth(r,"tray",0);var t1:=nth(r,"tray",1)
	var c0:=nth(r,"counter",0);var c1:=nth(r,"counter",1)
	var o0:=nth(r,"oven",0);var o1:=nth(r,"oven",1)
	fill(r,0,0,["dough","redfruit","cheese"])
	fill(r,1,1,["dough","redfruit","cheese"])
	r.use(0,t0);r.use(0,c0);r.use(1,t1);r.use(1,c1)
	check(r.s.stations[c0].item==Menu.key(I.BASE_7) and r.s.stations[c1].item==Menu.key(I.BASE_7) and r.s.hands==["",""],"two genuine completed raw trays on counters")
	guide(r,c0,"取交接桌的完整烤盘")
	r.use(1,c0);guide(r,o0,"配料齐全");r.use(1,o0)
	check(Rules.Cooking.processing(r.s,r.s.stations[o0])>0 and r.s.stations[c1].item==Menu.key(I.BASE_7),"one actual bake covers first order")
	check(Tutorial.service_step(r.s).is_empty(),"do not recommend duplicate tray when only accepted order covered")
	check(r.use(0,second.table)=="已点餐","real second accepted order")
	guide(r,c1,"取交接桌的完整烤盘")
	var cached:=Tutorial.service_step(r.s)
	r.tick(.1)
	check(is_same(cached,Tutorial.service_step(r.s)),"stable demand and unchanged tray reuse cached marker")
	r.use(0,c1);guide(r,o1,"配料齐全");r.use(0,o1)
	check(Rules.Cooking.processing(r.s,r.s.stations[o0])>0 and Rules.Cooking.processing(r.s,r.s.stations[o1])>0,"two genuine bakes for two real accepted orders")
	Rules.Cooking.tick(r.s,[],Menu.rules(3).bake_time+.1)
	r.use(0,nth(r,"rack",0));r.use(1,nth(r,"rack",1))
	r.use(0,o1);r.use(1,o0)
	check(r.s.hands==[first.dish,second.dish],"both canonical plates")
	check(r.use(1,first.table)=="上菜" and r.use(0,second.table)=="上菜","two actual matching orders served")
	r.use(0,o1);r.use(0,t1);r.use(1,o0);r.use(1,t0)
	check(r.s.stations[t0].item==Menu.key(I.TRAY_0) and r.s.stations[t1].item==Menu.key(I.TRAY_0),"both actual empty trays returned")

func run():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,6)
	r.s.day=5;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:Array=[]
	for j in 1600:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.pickup if g.pickup>=0 else g.table)
		waits=r.s.guests.filter(func(g):return g.state=="wait")
		if waits.size()>=3 and waits.map(func(g):return g.dish).has(Menu.key(I.CHICKEN_PIZZA_DISH)):break
	check(waits.size()>=3 and waits.map(func(g):return g.dish).has(Menu.key(I.PIZZA_DISH)),"three real orders")
	var salami:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.SALAMI_PIZZA_DISH))[0]
	var chicken:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.CHICKEN_PIZZA_DISH))[0]
	var plain:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.PIZZA_DISH))[0]
	check(chicken.type=="家庭" and plain.type=="家庭" and chicken.first==plain.first,"actual mixed family")
	var tray0:=nth(r,"tray",0);var tray1:=nth(r,"tray",1)
	var oven0:=nth(r,"oven",0);var oven1:=nth(r,"oven",1)
	var staged:=nth(r,"counter",1)
	fill(r,0,0,["dough","redfruit","cheese"])
	fill(r,1,1,["dough","redfruit","cheese","link"])
	check(r.s.stations[tray0].item==Menu.key(I.BASE_7) and r.s.stations[tray1].item==Menu.key(I.BASE_15),"actual different complete trays")
	chop(r,0,0,"hen")
	guide(r,tray0,"配料放入标记烤盘")
	r.use(0,tray0)
	check(r.s.stations[tray0].item==Menu.key(I.BASE_23),"actual chicken tray")
	r.use(1,tray1);guide(r,oven0,"配料齐全")
	r.use(1,oven0)
	Rules.Cooking.tick(r.s,[],3.0)
	r.use(0,tray0);guide(r,oven1,"配料齐全")
	r.use(0,oven1)
	check(Rules.Cooking.processing(r.s,r.s.stations[oven0])>0 and Rules.Cooking.processing(r.s,r.s.stations[oven1])>0,"both actual ovens heating")
	r.use(1,nth(r,"rack",1));r.use(1,staged)
	Rules.Cooking.tick(r.s,[],Menu.rules(3).bake_time+.1)
	guide(r,staged,"先取交接桌净盘")
	r.use(1,staged)
	var window:float=Tutorial.PizzaLesson._window(r.s,r.s.stations[oven0])
	Rules.Cooking.tick(r.s,[],maxf(0.0,window-3.9))
	guide(r,oven0,"用净盘取出")
	check(Tutorial.service_step(r.s).urgent,"actual older bake urgent marker")
	r.use(1,oven0)
	guide(r,salami.table,"香肠披萨完成")
	r.use(0,nth(r,"rack",0));r.use(0,oven1)
	guide(r,salami.table,"香肠披萨完成")
	check(r.use(1,salami.table)=="上菜","actual salami served")
	guide(r,chicken.table,"鸡肉披萨完成")
	check(r.use(0,plain.table)=="请核对订单" and r.s.hands[0]==chicken.dish,"wrong family order rejected")
	check(r.use(0,chicken.table)=="上菜" and chicken.state=="ready" and plain.state=="wait","family waits for its second dish")
	r.use(1,oven0);guide(r,tray0,"将空烤盘放回烤盘台")
	r.use(1,tray0)
	r.use(0,oven1);r.use(0,tray1)
	fill(r,0,0,["dough","redfruit","cheese"])
	r.use(0,tray0);r.use(0,oven0)
	Rules.Cooking.tick(r.s,[],Menu.rules(3).bake_time+.1)
	r.use(0,nth(r,"rack",0));r.use(0,oven0)
	guide(r,plain.table,"原味披萨完成")
	check(r.use(0,plain.table)=="上菜" and chicken.state=="eat" and plain.state=="eat","actual complete family service")
	_staged_raw_demand()
	print("PIZZA PEAK GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
