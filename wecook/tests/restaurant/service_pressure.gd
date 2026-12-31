extends SceneTree
const Rules:=preload("res://modes/restaurant/rules/restaurant.gd")
const Day:=Rules.Day
var checks:=0
var failures:=0
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func _initialize():run.call_deferred()
func demand(s:Dictionary)->int:
	return s.guests.filter(func(g):return g.state in ["queue","enter","order","wait"]).size()
func tick(r:Rules,seconds:float):
	for step in ceili(seconds/.1):
		r.tick(.1)
# Place genuine last-day state immediately before the final exit. The
# real rule tick must complete an active wash, but not require one.
func closing_wash(keep_work:bool,release:bool):
	var r:=Rules.new(1,"quick",0,0,0,1,"standard",12,3)
	check(r.advance(Rules.Layout.SPAWNS.slice(0,1))=="开始营业","closing lesson opens")
	var s:=r.s
	r.tick(.1)
	while s.guests[0].state!="order":r.tick(.1)
	var table:int=s.guests[0].table
	check(r.use(0,table)=="已点餐","closing real order")
	r.kitchen.set_hand(s,0,r.Menu.item_id(s.guests[0].dish))
	r.kitchen.add_stock(s,-1)
	check(r.use(0,table)=="上菜","closing real dish served")
	while s.guests[0].state!="leave":r.tick(.1)
	var sink:int=s.stations.find_custom(func(m):return m.kind=="sink")
	check(r.use(0,table)=="收盘","closing real dirty collected")
	r.use(0,sink)
	s.total=1
	s.spawned=1
	# Last diner has reached the exit, so this tick is the final transition.
	s.guests[0].step=-1
	s.guests[0].pos=Vector2(.62,5.9)
	r.workers[0]=sink if keep_work else -1
	r.tick(.1)
	r.tick(.1)
	if keep_work:
		check(s.phase=="open" and s.stations[sink].time>0.0,"active final wash survives guest departure")
		if release:r.workers[0]=-1
		tick(r,Rules.Menu.rules(s.family).wash_time+.1)
	check(s.phase=="summary","day still closes without indefinite cleanup")
	check(s.stock==(4 if keep_work and not release else 3),"only completed wash restores stock")
	check(s.stations[sink].item==("" if keep_work and not release else "dirty"),"unattended wash not forced")
func run():
	closing_wash(true,false)
	closing_wash(true,true)
	closing_wash(false,false)
	for players in [1,2]:
		for chapter in range(1,11):
			var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,chapter)
			var spawn:=Rules.Layout.SPAWNS.slice(0,players)
			var decor:int=r.s.stations.find_custom(func(m):return m.kind=="decor")
			if chapter==1:
				check(r.arrange(0,decor,Vector2i.ZERO,false,spawn).begins_with("面向"),"real opening decoration")
				check(r.arrange(0,-1,Vector2i(-5,2),false,spawn)=="已放置","real opening placement")
			check(r.advance(spawn)=="开始营业","actual lesson opens")
			var target:=Day.service_target(r.s,Rules.Layout.seats(r.s.stations).size())
			check(target==(1 if chapter==1 else 2 if players==1 else 3),"progressive demand target")
			var gap:=Day.arrival_gap(r.s,1)
			check(gap<=Day.interval(r.s),"authored interval is upper bound")
			check(r.s.total==Day.count(r.s),"daily guest budget unchanged")
			tick(r,gap+1.0)
			check(r.s.spawned==(1 if chapter==1 else 2),"real arrival pacing")
			var peak:=demand(r.s)
			# Do not greet customers: a third is held back rather than
			# flooding the entry with unaccepted orders.
			tick(r,gap+1.0)
			check(demand(r.s)<=2,"no extra unaccepted visitors")
			if chapter>1 and players==2:
				for g in r.s.guests:
					if g.state=="order":
						check(r.use(0,g.table)=="已点餐","real greeting releases admission")
			tick(r,1.0)
			check(demand(r.s)<=target,"bounded actual pending service")
			check(r.s.spawned<=r.s.total,"no additional infinite arrivals")
			print("Admission ",chapter," players ",players," prior ",peak," current ",demand(r.s)," target ",target)
	print("Restaurant pressure ",checks," checks ",failures," failures")
	quit(int(failures>0))
