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

func base(r,p:int):
	chop(r,p,"raw")
	r.use(p,find(r,"grill"))
	Rules.Cooking.tick(r.s,[],Menu.rules(0).cook_time+.01)
	r.use(p,find(r,"rack"))
	r.use(p,find(r,"grill"))
	if r.s.guests.any(func(g):return g.state=="wait"):plan(r,find(r,"bun"),"还缺面包")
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
	print("BURGER ORDER GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
