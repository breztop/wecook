extends "res://tests/restaurant/finale_service_flow.gd"
## Same deterministic grid-budget rules as the cooperative replay, one chef.
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var observed:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	var board:=find_kind("board")
	var grill:=find_kind("grill")
	var a:=[action("order",g.table),action("use",find_kind("raw")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",grill)]
	var deluxe:bool=g.dish==Menu.key(I.CHEESEBURGER_DISH)
	var table:=find_kind("counter")
	if deluxe:
		a.append_array([action("use",find_kind("cheese")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",table)])
	a.append_array([action("use",find_kind("rack")),action("bake",grill),action("use",grill),action("use",find_kind("bun"))])
	if deluxe:a.append(action("use",table))
	a.append(action("serve",g.table))
	return a
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,4)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,4):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		if day==2:check(Tutorial.hint(r.s).contains("煎肉时切芝士"),"solo day two actual parallel advice")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 3000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
			var tip:=Tutorial.hint(r.s)
			for token in ["煎肉时切芝士","芝士先放空桌","芝士与汉堡组合"]:
				if tip.contains(token):observed[token]=true
		total_time+=r.s.elapsed
		print("SOLO BURGER ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==3 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==13 and r.s.missed==0,"full solo course")
	check(observed.has("煎肉时切芝士") and observed.has("芝士与汉堡组合"),"actual heat overlap and shared assembly advice")
	print("SOLO BURGER ",checks," checks ",failures," failures, ", total_time,"s")
	quit(int(failures>0))
