extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func guide(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"actual guide "+str(step)+" target "+str(id)+" token "+token)
func fish(r,p:int,plate_source:int):
	r.use(p,find(r,"catch"));r.use(p,find(r,"board"))
	r.workers[p]=find(r,"board")
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(5).chop_time+.01);r.workers[p]=-1
	r.use(p,plate_source);r.use(p,find(r,"board"))
	check(r.s.hands[p]==Menu.key(I.FISH_PLATE),"actual fish plate")
func _raw_pot_handoff():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,5)
	# Isolated lesson day two; full touch test advances all three days.
	r.s.day=2
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","actual dual day opens")
	var guest:Dictionary={}
	for tick in 900:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order" and g.dish==Menu.key(I.FISH_ROLL):
				r.use(0,g.table);guest=g;break
		if not guest.is_empty():break
	check(not guest.is_empty(),"actual roll order")
	if guest.is_empty():return
	var stove:=find(r,"stove")
	var pass_id:=find(r,"counter")
	var raw:=Menu.key(I.POT_RAW)
	r.use(0,find(r,"rice"));r.use(0,stove)
	r.tick(3.0)
	var heat:float=r.s.stations[stove].time
	check(heat>=2.9 and r.s.stations[stove].item==raw,"real partial heat")
	r.use(0,stove)
	check(r.s.hands[0]==raw and is_equal_approx(r.s.hand_heat[0],heat),"one cook removes pot")
	guide(r,stove,"放回煮饭台")
	r.use(0,pass_id)
	r.tick(4.0)
	check(r.s.stations[pass_id].item==raw and is_equal_approx(r.s.stations[pass_id].time,heat),"actual stopped heat off range")
	guide(r,pass_id,"取回未熟米饭锅")
	r.use(1,pass_id)
	check(r.s.hands[1]==raw and is_equal_approx(r.s.hand_heat[1],heat),"partner retrieves actual same pot")
	guide(r,stove,"放回煮饭台")
	r.use(1,stove)
	check(r.s.hands==["",""] and is_equal_approx(r.s.stations[stove].time,heat),"partner returns same progress")
	r.tick(1.0)
	check(r.s.stations[stove].time>heat,"actual shared stove resumes")
	fish(r,0,find(r,"rack"))
	r.use(0,find(r,"nori"))
	r.tick(Menu.rules(5).boil_time-r.s.stations[stove].time+.1)
	guide(r,stove,"米饭已熟")
	r.use(0,stove)
	check(r.s.hands[0]==Menu.key(I.FISH_ROLL),"real roll from resumed rice")
	check(r.use(0,guest.table)=="上菜","actual dual service")

func run():
	for reverse in [false,true]:
		var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,5)
		r.s.day=2;r.advance(Rules.Layout.SPAWNS.slice(0,2))
		var waits:Array=[]
		for j in 1200:
			r.tick(.1)
			for g in r.s.guests:
				if g.state=="order":r.use(0,g.table)
			waits=r.s.guests.filter(func(g):return g.state=="wait")
			if waits.size()>=2:break
		check(waits.size()==2,"two real waiting orders")
		var normal:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.FISH_PLATE))[0]
		var roll:Dictionary=waits.filter(func(g):return g.dish==Menu.key(I.FISH_ROLL))[0]
		var rack:=find(r,"rack")
		var first:=find(r,"counter")
		var second:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
		fish(r,0,rack);guide(r,normal.table,"刺身完成")
		check(r.use(0,roll.table)=="请核对订单","wrong dish rejected")
		check(r.use(0,normal.table)=="上菜","sashimi served")
		# Real extra clean plate reserved on first table. Prep and rice
		# now use a second handoff table, not an imaginary inventory.
		r.use(0,rack);r.use(0,first)
		for tick in 80:r.tick(.1)
		check(r.s.stations[normal.table].item=="dirty","actual dirty plate pending while reserve staged")
		r.use(1,find(r,"rice"));r.use(1,find(r,"stove"))
		fish(r,0,rack);r.use(0,find(r,"nori"))
		Rules.Cooking.tick(r.s,[],Menu.rules(5).boil_time+.1)
		r.use(1,rack);r.use(1,find(r,"stove"))
		check(r.s.hands==[Menu.key(I.FISH_NORI),Menu.key(I.RICE_PLATE)],"actual independent two partial plates")
		guide(r,second,"一人先将配料盘放空桌")
		var actor:int=0 if reverse else 1
		r.use(actor,second)
		guide(r,second,"两盘可组合寿司")
		var before:int=r.s.stock
		r.use(1-actor,second)
		check(r.s.hands[1-actor]==Menu.key(I.FISH_ROLL) and r.s.stations[second].item=="plate" and r.s.stock==before,"two actual plate merge conserves spare in either direction")
		guide(r,roll.table,"寿司完成")
		check(r.use(1-actor,roll.table)=="上菜","actual sushi served")
		before=r.s.stock
		fish(r,0,second)
		check(r.s.stock==before,"real spare plate reused without rack")
	_raw_pot_handoff()
	print("SUSHI DUAL GUIDE ",checks," checks ",errors," failures")
	quit(int(errors>0))
