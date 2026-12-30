extends "res://tests/restaurant/finale_service_flow.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var observed:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	var target:int=g.table
	var board:=find_kind("board")
	var a:=[action("order",target),action("use",find_kind("lettuce")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",find_kind("rack")),action("use",board)]
	if g.dish==Menu.key(I.TOMATO_SALAD_DISH):
		var pass_table:=find_kind("counter")
		a.append_array([action("use",pass_table),action("use",find_kind("redfruit")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",pass_table),action("use",pass_table)])
	a.append(action("serve",target))
	return a
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,2)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,4):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		if day==1:check(Tutorial.hint(r.s).contains("先点餐"),"solo opening avoids two-player-only guidance")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 3000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
			var prompt:=Tutorial.hint(r.s,false)
			for message in ["先将生菜沙拉放空桌","生菜沙拉已放好","组合"]:
				if prompt.contains(message):observed[message]=true
		total_time+=r.s.elapsed
		print("SOLO SALAD ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==3 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==10 and r.s.missed==0,"full solo course")
	check(observed.size()==3,"observed genuine solo staging and assembly")
	print("SOLO SALAD ",checks," checks ",failures," failures, ",total_time,"s")
	quit(int(failures>0))
