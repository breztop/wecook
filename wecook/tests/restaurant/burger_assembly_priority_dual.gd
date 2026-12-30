extends "res://tests/restaurant/burger_order_guide.gd"
## Shared cooking rule actions with actual day-two orders. Contrast one
## pending deluxe with a valid complete classic once the next guest orders.
func scenario(classic_waiting:bool,base_held:bool):
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,4)
	r.s.day=2;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:=_await_orders(r,1)
	check(waits.size()==1 and waits[0].dish=="deluxe","actual first deluxe order")
	if waits.is_empty():return
	var deluxe:Dictionary=waits[0]
	var board:=find(r,"board");var grill:=find(r,"grill")
	var base_pass:=find(r,"counter")
	var beef_pass:int=r.s.stations.find_custom(func(m):return m.kind=="counter" and m.cell!=r.s.stations[base_pass].cell)
	base(r,0,false);r.use(0,base_pass)
	chop(r,1,"raw");r.use(1,grill)
	Rules.Cooking.tick(r.s,[],Menu.rules(0).cook_time+.1)
	r.use(1,find(r,"rack"));r.use(1,grill);r.use(1,beef_pass)
	chop(r,1,"cheese");r.use(1,board)
	check(r.s.stations[base_pass].item=="burger" and r.s.stations[board].item==Menu.key(I.CUT_CHEESE) and r.s.stations[beef_pass].item==Menu.key(I.BEEF_DISH) and r.s.hands==["",""],"actual ready pair plus spare partial")
	if classic_waiting:
		waits=_await_orders(r,2)
		check(waits.size()==2 and waits[1].dish=="burger","actual second classic order")
		if waits.size()!=2:return
		plan(r,base_pass,"取交接桌的原味汉堡")
		r.use(0,base_pass);plan(r,waits[1].table,"原味汉堡完成")
		check(r.use(0,waits[1].table)=="上菜","actual complete classic remains first")
		# The next deluxe now requires the spare beef; no unnecessary repeat.
		plan(r,beef_pass,"取交接桌的牛肉盘")
		r.use(0,beef_pass);r.use(0,find(r,"bun"))
	else:
		if not base_held:plan(r,base_pass,"取交接桌配料")
		r.use(0,base_pass)
	plan(r,board,"芝士与汉堡组合")
	r.use(0,board)
	if r.s.hands[0]=="":r.use(0,board)
	check(r.s.hands[0]=="deluxe" and r.use(0,deluxe.table)=="上菜","actual deluxe served")
	if not classic_waiting:
		check(r.s.stations[beef_pass].item==Menu.key(I.BEEF_DISH),"actual spare still available")
		waits=_await_orders(r,1)
		check(waits.size()==1 and waits[0].dish=="burger","actual next order")
		if waits.is_empty():return
		plan(r,beef_pass,"取交接桌的牛肉盘")
		r.use(1,beef_pass);r.use(1,find(r,"bun"))
		check(r.s.hands[1]=="burger" and r.use(1,waits[0].table)=="上菜","actual spare becomes next classic")
	for i in 250:
		r.tick(.1)
		if r.s.stations.any(func(m):return m.kind=="table" and m.item=="dirty"):break
	for i in 2:
		var table:int=r.s.stations.find_custom(func(m):return m.kind=="table" and m.item=="dirty")
		if table<0:
			for j in 250:
				r.tick(.1)
				table=r.s.stations.find_custom(func(m):return m.kind=="table" and m.item=="dirty")
				if table>=0:break
		check(table>=0,"actual dirty plate")
		if table<0:return
		var sink:=find(r,"sink")
		r.use(i,table);r.use(i,sink)
		r.workers[i]=sink;Rules.Cooking.tick(r.s,r.workers,Menu.rules(0).wash_time+.1);r.workers[i]=-1
	check(r.s.stock==4 and r.s.hands==["",""],"actual two plates restored")
func run():
	scenario(false,false)
	scenario(false,true)
	scenario(true,false)
	print("BURGER ASSEMBLY PRIORITY DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
