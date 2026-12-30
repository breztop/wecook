extends "res://tests/restaurant/sushi_dual_guide.gd"
## Actual menu orders, clean plate exchange and independent empty-hand
## partner pickup, for both complete dishes.
func scenario(wants_roll:bool,partner_free:bool):
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,5)
	r.s.day=2;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var wanted:=Menu.key(I.FISH_ROLL if wants_roll else I.FISH_PLATE)
	var guest:Dictionary={}
	for i in 1200:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order" and g.dish==wanted:
				r.use(0,g.table);guest=g;break
		if not guest.is_empty():break
	check(not guest.is_empty(),"actual matching guest")
	if guest.is_empty():return
	var pass_id:=find(r,"counter");var stove:=find(r,"stove");var rack:=find(r,"rack")
	if wants_roll:
		r.use(0,find(r,"rice"));r.use(0,stove)
	fish(r,0,rack)
	if wants_roll:
		r.use(0,find(r,"nori"));Rules.Cooking.tick(r.s,[],Menu.rules(5).boil_time+.1);r.use(0,stove)
	check(r.s.hands[0]==wanted,"actual completed matching dish")
	r.use(0,pass_id);r.use(0,rack)
	if not partner_free:r.use(1,find(r,"catch"))
	check(r.s.hands[0]=="plate" and r.s.stations[pass_id].item==wanted,"actual held clean plate and completed staged dish")
	var before:int=r.s.stock
	var swap:=Rules.Cooking.simulate(r.s,r.s.stations[pass_id],"plate")
	check(swap.get("hand","")==wanted and swap.get("item","")=="plate" and swap.stock==before,"actual canonical plate swap plan")
	if partner_free:
		guide(r,pass_id,"取交接桌")
		r.use(1,pass_id)
		check(r.s.hands==["plate",wanted] and r.s.stations[pass_id].item=="","empty-hand teammate pickup avoids exchange")
	else:
		guide(r,pass_id,"用净盘交换寿司" if wants_roll else "用净盘交换刺身")
		r.use(0,pass_id)
		check(r.s.hands[0]==wanted and r.s.stations[pass_id].item=="plate" and r.s.stock==before,"actual exchange keeps spare plate")
	var chef:=1 if partner_free else 0
	guide(r,guest.table,"寿司完成" if wants_roll else "刺身完成")
	check(r.use(chef,guest.table)=="上菜","actual matching dish served")
	for i in 250:
		r.tick(.1)
		if r.s.stations[guest.table].item=="dirty":break
	r.use(chef,guest.table);var sink:=find(r,"sink");r.use(chef,sink)
	r.workers[chef]=sink;Rules.Cooking.tick(r.s,r.workers,Menu.rules(5).wash_time+.1);r.workers[chef]=-1
	check(r.s.stock==before+1 and r.s.hands[chef]=="","actual washed plate")
	var board:=find(r,"board")
	if partner_free:
		r.use(1,find(r,"catch"));r.use(1,board)
	else:r.use(1,board)
	r.workers[1]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(5).chop_time+.1);r.workers[1]=-1
	var stock:int=r.s.stock
	if not partner_free:r.use(0,pass_id)
	r.use(0,board)
	check(r.s.hands[0]==Menu.key(I.FISH_PLATE) and r.s.stock==stock,"actual spare clean plate independently reused")
func run():
	scenario(false,false)
	scenario(true,false)
	scenario(true,true)
	print("SUSHI PLATE SWAP DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
