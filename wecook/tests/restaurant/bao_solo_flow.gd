extends "res://tests/restaurant/finale_service_flow.gd"
## Deterministic single-chef travel/hand-action budget through all four days.
func make_pizza(_p:int,g:Dictionary)->Array:
	var pork:bool=g.dish==Menu.key(I.PORK_BAO_DISH)
	var mix:=find_kind("bao_mix")
	var proof:=find_kind("bao_proof")
	var form:=find_kind("bao_form")
	var roll:=find_kind("bao_roll")
	var board:=find_kind("board")
	var steam:=find_kind("steam")
	var counter:=find_kind("counter",1)
	var a:=[action("order",g.table),action("use",find_kind("flour")),action("use",mix),action("work",mix,Menu.rules(r.s.family).mix_time+DT),action("use",mix),action("use",proof)]
	if pork:
		a.append_array([action("use",find_kind("pork")),action("use",board),action("work",board,Menu.rules(r.s.family).chop_time+DT),action("use",board),action("use",counter)])
	a.append_array([action("bake",proof),action("use",proof)])
	if pork:
		a.append_array([action("use",roll),action("work",roll,Menu.State.BAO_ROLL_TIME+DT),action("use",roll),action("use",form),action("use",counter),action("use",form)])
	else:a.append(action("use",form))
	a.append_array([action("work",form,Menu.State.BAO_FORM_TIME+DT),action("use",form),action("use",steam),action("use",find_kind("rack")),action("bake",steam),action("use",steam),action("serve",g.table)])
	return a

func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,8)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,5):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 5000:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
		total_time+=r.s.elapsed
		print("SOLO BAO ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==4 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==18 and r.s.missed==0,"full solo course")
	print("SOLO BAO ",checks," checks ",failures," failures, ", total_time,"s")
	quit(int(failures>0))
