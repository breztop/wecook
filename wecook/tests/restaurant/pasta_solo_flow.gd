extends "res://tests/restaurant/finale_service_flow.gd"
## Same deterministic grid-budget rules as the cooperative replay, one chef.
func make_pizza(_p:int,g:Dictionary)->Array:
	var dish:=Menu.item_id(g.dish)
	var source:="raw" if dish==I.BEEF_PASTA_DISH else "cap" if dish==I.MUSHROOM_PASTA_DISH else "redfruit"
	var stove:=find_kind("stove");var grill:=find_kind("grill");var board:=find_kind("board")
	return [action("order",g.table),
		action("use",find_kind("noodles")),action("use",stove),
		action("use",find_kind(source)),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",grill),
		action("use",find_kind("rack")),action("bake",stove),action("use",stove),action("bake",grill),action("use",grill),action("serve",g.table)]
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,7)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,5):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 3000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
		total_time+=r.s.elapsed
		print("SOLO PASTA ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==4 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==22 and r.s.missed==0,"full solo course")
	print("SOLO PASTA ",checks," checks ",failures," failures, ", total_time,"s")
	quit(int(failures>0))
