extends "res://tests/restaurant/finale_service_flow.gd"
## Single-cook true three-day beginner course, with actual legal flower move.
func make_pizza(_p:int,g:Dictionary)->Array:
	var board:=find_kind("board")
	return [action("order",g.table),action("use",find_kind("lettuce")),action("use",board),
		action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",find_kind("rack")),
		action("use",board),action("serve",g.table)]
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,1)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	var decor:=find_kind("decor")
	check(r.arrange(0,decor,Vector2i.ZERO,false,spawn).begins_with("面向"),"pick actual flower")
	check(r.arrange(0,-1,Vector2i(-5,2),false,spawn)=="已放置" and r.s.tutorial_placed,"place flower")
	for day in range(1,4):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 2000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
		total_time+=r.s.elapsed
		print("SOLO OPENING ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==3 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==6 and r.s.missed==0,"full solo tutorial")
	print("SOLO OPENING ",checks," checks ",failures," failures, ",total_time,"s")
	quit(int(failures>0))
