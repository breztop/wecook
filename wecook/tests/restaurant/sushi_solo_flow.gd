extends "res://tests/restaurant/finale_service_flow.gd"
## Same deterministic grid-budget rules as the cooperative replay, one chef.
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
var observed:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	var roll:bool=g.dish==Menu.key(I.FISH_ROLL)
	var board:=find_kind("board")
	var stove:=find_kind("stove")
	var a:=[action("order",g.table)]
	if roll:a.append_array([action("use",find_kind("rice")),action("use",stove)])
	a.append_array([action("use",find_kind("catch")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",find_kind("rack")),action("use",board)])
	if roll:a.append_array([action("use",find_kind("nori")),action("bake",stove),action("use",stove)])
	a.append(action("serve",g.table))
	return a
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,5)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,4):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		if day==2:check(Tutorial.hint(r.s).contains("先煮饭再切鱼"),"solo opening uses overlapping heat")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 3000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
			var tip:=Tutorial.hint(r.s)
			for token in ["煮饭时切鱼装盘","先取海苔","米饭已熟"]:
				if tip.contains(token):observed[token]=true
		total_time+=r.s.elapsed
		print("SOLO SUSHI ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==3 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==15 and r.s.missed==0,"full solo course")
	check(observed.has("煮饭时切鱼装盘") and observed.has("米饭已熟"),"actual heat overlap and assembly advice")
	print("SOLO SUSHI ",checks," checks ",failures," failures, ", total_time,"s")
	quit(int(failures>0))
