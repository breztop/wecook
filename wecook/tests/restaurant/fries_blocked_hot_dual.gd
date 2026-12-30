extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Fry:=Tutorial.FryLesson
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func guide(r,id:int,token:String):
	var plan:=Tutorial.service_step(r.s)
	check(plan.get("target",-1)==id and str(plan.get("message","")).contains(token),"actual guide "+str(plan)+" expected "+token)
func chop(r,p:int):
	var board:=find(r,"board")
	r.use(p,find(r,"potato"));r.use(p,board)
	r.workers[p]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(8).chop_time+.01);r.workers[p]=-1
	r.use(p,board)
func scenario(other_free:bool):
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,3)
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var g:Dictionary={}
	for i in 600:
		r.tick(.1)
		for guest in r.s.guests:
			if guest.state=="order":g=guest;break
		if not g.is_empty():break
	check(not g.is_empty(),"actual guest")
	if g.is_empty():return
	r.use(0,g.table)
	var board:=find(r,"board");var fryer:=find(r,"fryer");var rack:=find(r,"rack")
	var pass0:=find(r,"counter")
	var pass1:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
	var cut:=Menu.key(I.CUT_POTATO)
	chop(r,0);r.use(0,fryer)
	r.use(0,rack);r.use(0,pass0);r.use(1,rack);r.use(1,pass1)
	chop(r,1)
	if not other_free:r.use(0,find(r,"potato"))
	Rules.Cooking.tick(r.s,[],Menu.rules(8).cook_time+.1)
	check(r.s.hands[1]==cut and r.s.stations[board].item=="" and r.s.stations[pass0].item=="plate" and r.s.stations[pass1].item=="plate","actual staged potato and clean plates")
	check(r.s.stations[fryer].item==Menu.key(I.HOT_POTATO),"actual hot batch")
	if other_free:
		guide(r,pass0,"取空桌净盘")
		r.use(0,pass0)
	else:
		guide(r,board,"土豆先放砧板")
		r.use(1,board)
		check(r.s.stations[board].item==cut and r.s.hands[1]=="","actual spare cut potato retained")
		guide(r,pass0,"取空桌净盘")
		r.use(1,pass0)
	var chef:=0 if other_free else 1
	guide(r,fryer,"拿盘装盘")
	r.use(chef,fryer)
	check(r.s.hands[chef]==g.dish and r.use(chef,g.table)=="上菜","actual matched fries served")
	for i in 250:
		r.tick(.1)
		if r.s.stations[g.table].item=="dirty":break
	r.use(chef,g.table);var sink:=find(r,"sink");r.use(chef,sink)
	r.workers[chef]=sink;Rules.Cooking.tick(r.s,r.workers,Menu.rules(8).wash_time+.1);r.workers[chef]=-1
	check(r.s.stock==3 and r.s.hands[chef]=="" and r.s.stations[pass1].item=="plate","actual washed plate plus spare staged clean plate")
func run():
	scenario(true)
	scenario(false)
	print("FRY BLOCKED HOT DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
