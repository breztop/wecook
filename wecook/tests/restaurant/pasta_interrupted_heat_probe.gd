extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
func run():
	var baseline:="--baseline" in OS.get_cmdline_user_args()
	var r:=Rules.new(1,"quick",0,0,0,1,"standard",12,7)
	r.advance(Rules.Layout.SPAWNS.slice(0,1))
	for i in 500:
		r.tick(.1)
		if r.s.guests.any(func(g):return g.state=="order"):
			r.use(0,r.s.guests.filter(func(g):return g.state=="order")[0].table);break
	var stove:=find(r,"stove")
	var hand:=Menu.key(I.PASTA_RAW)
	var pass_id:=find(r,"counter")
	r.use(0,find(r,"noodles"));r.use(0,stove)
	r.cook_tick([],2.0)
	r.use(0,stove)
	check(r.s.hands[0]==hand,"raw pot can be moved")
	print("held ",r.s.hands," heat ",r.s.hand_heat," plan ",Tutorial.service_step(r.s)," expected ",stove)
	check(Tutorial.service_step(r.s).get("target",-1)==(-1 if baseline else stove),"held pot guide target")
	r.use(0,pass_id)
	check(r.s.stations[pass_id].item==hand,"raw pot staged")
	print("staged ",r.s.stations[pass_id]," plan ",Tutorial.service_step(r.s)," expected ",pass_id)
	check(Tutorial.service_step(r.s).get("target",-1)==(-1 if baseline else pass_id),"staged pot guide target")
	r.use(0,pass_id);r.use(0,stove)
	check(r.s.stations[stove].item==hand,"raw pot returned")
	print("PASTA INTERRUPTED PROBE ",errors," failures")
	quit(int(errors>0))
