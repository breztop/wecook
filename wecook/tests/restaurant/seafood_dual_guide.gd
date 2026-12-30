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
func guide(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"guide "+str(step)+" target "+str(id)+" token "+token)
func ready_raw(r,p:int,crab:bool):
	var source:=find(r,"dirty_crab" if crab else "dirty_lobster")
	var dirty:=Menu.key(I.DIRTY_CRAB if crab else I.DIRTY_LOBSTER)
	var clean:=Menu.key(I.CRAB if crab else I.LOBSTER_RAW)
	var rinse:=find(r,"rinse");var board:=find(r,"board")
	r.use(p,source)
	check(r.s.hands[p]==dirty,"actual catch")
	r.use(p,find(r,"sink"));check(r.s.hands[p]==dirty,"plate sink rejects seafood")
	r.use(p,rinse);r.workers[p]=rinse
	Rules.Cooking.tick(r.s,r.workers,Menu.State.FoodRules.RINSE_TIME+.01);r.workers[p]=-1
	r.use(p,rinse);check(r.s.hands[p]==clean,"actual rinse")
	if crab:
		r.use(p,board);r.workers[p]=board
		Rules.Cooking.tick(r.s,r.workers,Menu.rules(4).chop_time+.01);r.workers[p]=-1
		r.use(p,board);check(r.s.hands[p]==Menu.key(I.CUT_CRAB),"actual crab chopping")
func waiting_orders(r,n:int)->Array:
	var waits:Array=[]
	for i in 2000:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table)
		waits=r.s.guests.filter(func(g):return g.state=="wait")
		if waits.size()>=n:break
	return waits

func rinse_only(r,p:int,kind:String,clean:String):
	var rinse:=find(r,"rinse")
	r.use(p,find(r,kind));r.use(p,rinse)
	r.workers[p]=rinse;Rules.Cooking.tick(r.s,r.workers,Menu.State.FoodRules.RINSE_TIME+.01);r.workers[p]=-1
	check(r.s.stations[rinse].item==clean,"actual cleaned seafood retained in rinse")

func blocked_crab_board():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,9)
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:=waiting_orders(r,2)
	check(waits.size()==2 and waits.all(func(g):return g.dish==Menu.key(I.STEAMED_CRAB_DISH)),"two actual crab orders")
	if waits.size()<2:return
	var board:=find(r,"board");var rinse:=find(r,"rinse");var rack:=find(r,"rack")
	var pass0:=find(r,"counter");var pass1:=nth(r,"counter",1)
	var steam0:=nth(r,"steam",0);var steam1:=nth(r,"steam",1)
	ready_raw(r,0,true);r.use(0,board)
	r.use(0,rack);r.use(0,pass0);r.use(1,rack);r.use(1,pass1)
	rinse_only(r,1,"dirty_crab",Menu.key(I.CRAB))
	check(r.s.stations[board].item==Menu.key(I.CUT_CRAB) and r.s.hands==["",""] and r.s.stations[pass0].item=="plate" and r.s.stations[pass1].item=="plate","actual both passes occupied with blocked rinsed crab")
	guide(r,board,"砧板螃蟹已切好")
	r.use(0,board);guide(r,steam0,"螃蟹已切好");r.use(0,steam0)
	guide(r,rinse,"取走再切配");r.use(1,rinse);guide(r,board,"放砧板切配");r.use(1,board)
	r.workers[1]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(4).chop_time+.01);r.workers[1]=-1
	r.use(1,board);r.use(1,steam1)
	Rules.Cooking.tick(r.s,[],Menu.rules(4).steam_time+.1)
	r.use(0,pass0);r.use(0,steam0);r.use(1,pass1);r.use(1,steam1)
	check(r.s.hands==[waits[0].dish,waits[1].dish],"actual both steamed crabs")
	check(r.use(0,waits[0].table)=="上菜" and r.use(1,waits[1].table)=="上菜","both genuine crab orders served")

func blocked_lobster_steam():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,9)
	r.s.day=4;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:=waiting_orders(r,4)
	check(waits.size()==4,"actual four waiting seafood orders")
	if waits.size()<4:return
	var rinse:=find(r,"rinse");var rack:=find(r,"rack")
	var pass0:=find(r,"counter");var pass1:=nth(r,"counter",1)
	var steam0:=nth(r,"steam",0);var steam1:=nth(r,"steam",1)
	ready_raw(r,0,false);r.use(0,pass0);ready_raw(r,1,true);r.use(1,pass1)
	rinse_only(r,1,"dirty_lobster",Menu.key(I.LOBSTER_RAW))
	r.use(0,pass0);r.use(0,steam0);r.use(1,pass1);r.use(1,steam1)
	r.use(0,rack);r.use(0,pass0);r.use(1,rack);r.use(1,pass1)
	check(Rules.Cooking.processing(r.s,r.s.stations[steam0])>0 and Rules.Cooking.processing(r.s,r.s.stations[steam1])>0,"actual both steamers occupied")
	guide(r,pass0,"蒸制中，先取交接桌净盘")
	r.use(0,pass0);guide(r,rinse,"取洗净海鲜先放交接桌")
	r.use(1,rinse);r.use(1,pass0)
	check(r.s.stations[pass0].item==Menu.key(I.LOBSTER_RAW) and r.s.stations[rinse].item=="" and r.s.hands[0]=="plate","actual freed rinse and retained lobster, spare clean plate")

func run():
	blocked_crab_board()
	blocked_lobster_steam()
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,9)
	r.s.day=3;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:Array=[]
	for i in 1400:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table)
		waits=r.s.guests.filter(func(g):return g.state=="wait")
		if waits.size()>=2:break
	check(waits.size()==2 and waits[0].dish!=waits[1].dish,"two actual distinct seafood orders")
	var crab:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.STEAMED_CRAB_DISH))[0]
	var lobster:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.STEAMED_LOBSTER_DISH))[0]
	var steam0:=nth(r,"steam",0);var steam1:=nth(r,"steam",1)
	var counter:=find(r,"counter");var second:=nth(r,"counter",1)
	ready_raw(r,0,true);r.use(0,counter)
	ready_raw(r,1,false)
	r.use(1,steam1)
	Rules.Cooking.tick(r.s,[],3.0)
	r.use(0,counter);r.use(0,steam0)
	check(Rules.Cooking.processing(r.s,r.s.stations[steam0])>0.0 and Rules.Cooking.processing(r.s,r.s.stations[steam1])>0.0,"two actual steamers independently heating")
	r.use(1,find(r,"rack"));r.use(1,second)
	Rules.Cooking.tick(r.s,[],Menu.rules(4).steam_time+.1)
	guide(r,second,"取交接桌净盘")
	r.use(1,second)
	var window:=Tutorial.SeafoodLesson._window(r.s,r.s.stations[steam1])
	Rules.Cooking.tick(r.s,[],maxf(0.0,window-3.9))
	guide(r,steam1,"用净盘取出")
	check(Tutorial.service_step(r.s).urgent,"actual earlier steamer urgency")
	r.use(1,steam1)
	r.use(0,find(r,"rack"));r.use(0,steam0)
	check(r.s.hands==[crab.dish,lobster.dish],"both distinct actual dishes")
	var earlier:Dictionary=waits[0]
	guide(r,earlier.table,"完成")
	check(r.use(1,crab.table)=="请核对订单","wrong seafood rejection")
	check(r.use(1,lobster.table)=="上菜","actual lobster served")
	check(r.use(0,crab.table)=="上菜","actual crab served")
	for i in 90:r.tick(.1)
	var sink:=find(r,"sink")
	r.use(0,crab.table);guide(r,sink,"放入水槽")
	r.use(0,sink);r.workers[0]=sink
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(4).wash_time+.1);r.workers[0]=-1
	check(r.s.stock==r.s.plates-1,"real plate stock restored once")
	print("SEAFOOD DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
