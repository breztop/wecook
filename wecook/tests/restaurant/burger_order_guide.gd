extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Map:=Rules.Map
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func plan(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"actual plan "+str(step)+" target "+str(id)+" token "+token)

func chop(r,p:int,kind:String):
	r.use(p,find(r,kind))
	r.use(p,find(r,"board"))
	r.workers[p]=find(r,"board")
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(0).chop_time+.01)
	r.workers[p]=-1
	r.use(p,find(r,"board"))

func base(r,p:int,verify_hint:=true):
	chop(r,p,"raw")
	r.use(p,find(r,"grill"))
	Rules.Cooking.tick(r.s,[],Menu.rules(0).cook_time+.01)
	r.use(p,find(r,"rack"))
	r.use(p,find(r,"grill"))
	if verify_hint and r.s.guests.any(func(g):return g.state=="wait"):plan(r,find(r,"bun"),"还缺面包")
	r.use(p,find(r,"bun"))
	check(r.s.hands[p]=="burger","actual base")

func _await_orders(r,count:int)->Array:
	for i in 1200:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table)
		var waits:Array=r.s.guests.filter(func(g):return g.state=="wait")
		if waits.size()>=count:return waits
	check(false,"real waiting orders")
	return []

func _staged_deadline_dual():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,4)
	# Isolate day two; the full touchscreen course traverses all days.
	r.s.day=2
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","dual actual day starts")
	var seated:Array=[]
	for n in 900:
		r.tick(.1)
		seated=r.s.guests.filter(func(g):return g.state=="order")
		if seated.size()==2:break
	check(seated.size()==2,"dual two actual seated guests")
	if seated.size()!=2:return
	var first:Dictionary=seated[0]
	var second:Dictionary=seated[1]
	check(first.dish=="deluxe" and second.dish=="burger","two distinct real dishes")
	check(r.use(0,second.table)=="已点餐","later-arriving classic accepted first")
	r.tick(12.0)
	check(r.use(1,first.table)=="已点餐" and second.left<first.left,"deluxe accepted later; real deadline reversed")
	var cheese_counter:=find(r,"counter")
	var plain_counter:int=r.s.stations.find_custom(func(m):return m.kind=="counter" and m.cell!=r.s.stations[cheese_counter].cell)
	base(r,0,false)
	check(r.use(0,plain_counter)=="放下","first cook stages completed classic")
	base(r,1,false);chop(r,0,"cheese")
	check(r.use(0,cheese_counter)=="放下","actual cut cheese handoff")
	r.use(1,cheese_counter)
	check(r.s.hands[1]=="deluxe" and r.use(1,cheese_counter)=="放下","second cook stages completed deluxe")
	check(r.s.hands==["",""] and r.s.stock==2,"both actual plates staged")
	plan(r,plain_counter,"取交接桌的原味汉堡")
	var prior:=Tutorial.service_step(r.s)
	r.tick(.1)
	check(is_same(prior,Tutorial.service_step(r.s)),"unchanged deadline ordering reuses cached marker")
	check(r.use(1,plain_counter)=="拿取" and r.s.hands[1]=="burger","other cook retrieves urgent staged burger")
	plan(r,second.table,"原味汉堡完成")
	check(r.use(1,first.table)=="请核对订单","actual wrong dual table rejects")
	check(r.use(1,second.table)=="上菜","actual urgent dual service")
	plan(r,cheese_counter,"取交接桌的芝士汉堡")
	check(r.use(0,cheese_counter)=="拿取" and r.use(0,first.table)=="上菜","other actual staged recipe served")
	check(r.s.hands==["",""],"dual hands clear after both orders")

func run():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,4)
	r.s.day=2
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:=_await_orders(r,2)
	var normal:Dictionary=waits.filter(func(g):return g.dish=="burger")[0]
	var deluxe:Dictionary=waits.filter(func(g):return g.dish=="deluxe")[0]
	base(r,0);chop(r,1,"cheese")
	var counter:=find(r,"counter")
	plan(r,normal.table,"原味汉堡完成")
	check(r.use(0,deluxe.table)=="请核对订单" and r.s.hands[0]=="burger","wrong order does not consume")
	check(r.use(0,normal.table)=="上菜","actual regular served")
	base(r,0)
	plan(r,counter,"芝士先放空桌")
	r.use(1,counter)
	plan(r,counter,"芝士与汉堡组合")
	r.use(0,counter)
	plan(r,deluxe.table,"芝士汉堡完成")
	check(r.use(0,deluxe.table)=="上菜","actual deluxe served")
	check(r.s.hands==["",""],"both hands clear")
	# Burn recovery even when a different complete meal is staged:
	# the cook holding the pan must finish cleaning, not see the meal
	# pickup recommendation from the old generic tutorial.
	base(r,0);r.use(0,counter)
	chop(r,1,"raw");r.use(1,find(r,"grill"))
	Rules.Cooking.tick(r.s,[],Menu.rules(0).cook_time+Menu.rules(0).burn_grace+.1)
	plan(r,find(r,"grill"),"空手取出焦锅")
	r.use(1,find(r,"grill"))
	plan(r,find(r,"trash"),"保留空锅")
	r.use(1,find(r,"trash"))
	plan(r,find(r,"grill"),"放回煎锅台")
	r.use(1,find(r,"grill"))
	check(r.s.stations[find(r,"grill")].item==Menu.key(I.SKILLET),"real empty pan returned")
	check(r.s.stations[counter].item=="burger","staged actual burger survived recovery")
	_staged_deadline_dual()
	print("BURGER ORDER GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
