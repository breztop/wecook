extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func guide(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"actual guide "+str(step)+" target "+str(id)+" token "+token)
func chop(r,p:int,source:String):
	var board:=find(r,"board")
	r.use(p,find(r,source));r.use(p,board)
	r.workers[p]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(7).chop_time+.01);r.workers[p]=-1
	r.use(p,board);r.use(p,find(r,"grill"))
func stage_cut(r,p:int,source:String,dest:int):
	var board:=find(r,"board")
	r.use(p,find(r,source));r.use(p,board)
	r.workers[p]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(7).chop_time+.01);r.workers[p]=-1
	if dest!=board:r.use(p,board);r.use(p,dest)
	check(Menu.item_id(r.s.stations[dest].item) in Menu.State.PAN_FOOD,"actual staged cut topping")

func staged_topping_orders():
	for day in [1,2,3]:
		var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,7)
		r.s.day=day;r.advance(Rules.Layout.SPAWNS.slice(0,2))
		var dish:=Menu.key([I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH][day-1])
		var source:String=["redfruit","raw","cap"][day-1]
		var guest:Dictionary={}
		for i in 2500:
			r.tick(.1)
			for g in r.s.guests:
				if g.state=="order" and g.dish==dish:r.use(0,g.table);guest=g;break
			if not guest.is_empty():break
		check(not guest.is_empty(),"actual selected order")
		if guest.is_empty():continue
		var first:=find(r,"counter")
		var second:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
		if day==3:second=find(r,"board")
		stage_cut(r,1,"cap" if source!="cap" else "raw",first)
		stage_cut(r,1,source,second)
		var correct:String=r.s.stations[second].item
		var wrong:String=r.s.stations[first].item
		var stove:=find(r,"stove");var grill:=find(r,"grill")
		r.use(0,find(r,"noodles"));r.use(0,stove)
		guide(r,second,"取砧板已切配料" if day==3 else "取交接桌已切配料")
		r.use(0,second)
		check(r.s.hands[0]==correct and r.s.stations[first].item==wrong,"correct cut retrieved by other chef, wrong retained")
		guide(r,grill,"已切配料放入空煎锅")
		r.use(0,grill)
		check(Menu.item_id(r.s.stations[grill].item) in Menu.State.PAN_FOOD.values(),"real pan loads")
		Rules.Cooking.tick(r.s,[],Menu.rules(7).boil_time+.1)
		r.use(1,find(r,"rack"));r.use(1,stove);r.use(1,grill)
		check(r.s.hands[1]==dish and r.s.stations[first].item==wrong,"real matching finished dish, other cut preserved")
		guide(r,guest.table,"送到已点餐")
		check(r.use(1,guest.table)=="上菜","actual correct meal served")

func run():
	staged_topping_orders()
	for reverse in [false,true]:
		var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,7)
		r.s.day=4;r.advance(Rules.Layout.SPAWNS.slice(0,2))
		var waits:Array=[]
		for i in 1800:
			r.tick(.1)
			for g in r.s.guests:
				if g.state=="order":r.use(0,g.table)
			waits=r.s.guests.filter(func(g):return g.state=="wait")
			if waits.size()>=2:break
		var tomato:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.TOMATO_PASTA_DISH))[0]
		var beef:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.BEEF_PASTA_DISH))[0]
		var first:=find(r,"counter")
		var second:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
		var stove:=find(r,"stove");var grill:=find(r,"grill");var rack:=find(r,"rack")
		r.use(0,find(r,"noodles"));r.use(0,stove)
		guide(r,find(r,"redfruit"),"另一人切配料")
		# An actual wrong mushroom topping was cooked. Stage it, rather
		# than spending the neutral pasta plate on the wrong order.
		chop(r,1,"cap")
		Rules.Cooking.tick(r.s,[],Menu.rules(7).boil_time+.1)
		r.use(0,rack);r.use(0,stove);r.use(0,first)
		guide(r,rack,"不是当前订单所需")
		r.use(1,rack);guide(r,grill,"不是当前订单所需")
		r.use(1,grill);guide(r,second,"当前订单不需要这份配料")
		r.use(1,second)
		check(r.s.stations[second].item==Menu.key(I.SAUTEED_MUSHROOM_DISH) and r.s.stations[first].item==Menu.key(I.PASTA_DISH),"real separated matching and unmatched halves")
		guide(r,find(r,"redfruit"),"取当前订单的标记配料")
		r.use(0,first);chop(r,1,"redfruit")
		Rules.Cooking.tick(r.s,[],Menu.rules(7).cook_time+.1)
		r.use(1,rack);r.use(1,grill)
		check(r.s.hands==[Menu.key(I.PASTA_DISH),Menu.key(I.SAUCE_DISH)],"two actual half plates")
		guide(r,first,"一人先将配料盘放空桌")
		var actor:int=0 if reverse else 1
		r.use(actor,first);guide(r,first,"两盘可组合意面")
		var before:int=r.s.stock
		r.use(1-actor,first)
		check(r.s.hands[1-actor]==tomato.dish and r.s.stations[first].item=="plate" and r.s.stock==before,"actual merge retains plate in both directions")
		guide(r,tomato.table,"番茄意面完成")
		check(r.use(1-actor,beef.table)=="请核对订单","wrong order rejected")
		check(r.use(1-actor,tomato.table)=="上菜","real tomato served")
		# Reuse the actual spare for the next correct beef pasta.
		r.use(0,find(r,"noodles"));r.use(0,stove)
		chop(r,1,"raw")
		Rules.Cooking.tick(r.s,[],Menu.rules(7).boil_time+.1)
		guide(r,first,"先取交接桌净盘")
		before=r.s.stock
		r.use(0,first)
		check(r.s.stock==before and r.s.hands[0]=="plate","spare without stock consumption")
		r.use(0,stove);r.use(0,grill)
		check(r.s.hands[0]==beef.dish and r.s.stations[second].item==Menu.key(I.SAUTEED_MUSHROOM_DISH),"correct beef, unused mushroom preserved")
		guide(r,beef.table,"牛肉意面完成")
		check(r.use(0,beef.table)=="上菜","real beef served")
	print("PASTA DUAL GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
