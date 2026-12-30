extends "res://tests/restaurant/finale_service_flow.gd"
## Same deterministic grid-budget rules as the cooperative replay, one chef.
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var observed:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	var board:=find_kind("board")
	var fryer:=find_kind("fryer")
	return [action("order",g.table),action("use",find_kind("potato")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",fryer),action("use",find_kind("rack")),action("bake",fryer),action("use",fryer),action("serve",g.table)]
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,3)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,4):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		if day==1:check(Tutorial.hint(r.s).contains("加热时取净盘"),"solo opening does not require handoff")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 3000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
			var tip:=Tutorial.hint(r.s)
			for token in ["油炸中","薯条已炸好"]:
				if tip.contains(token):observed[token]=true
		total_time+=r.s.elapsed
		print("SOLO FRIES ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==3 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==11 and r.s.missed==0,"full solo course")
	check(observed.size()==2,"observed actual heat and plate prompts")
	print("SOLO FRIES ",checks," checks ",failures," failures, ", total_time,"s")
	quit(int(failures>0))
