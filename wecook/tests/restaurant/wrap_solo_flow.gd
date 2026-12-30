extends "res://tests/restaurant/finale_service_flow.gd"
## Real canonical cooking actions with deterministic legal travel budget.
const Store:=preload("res://modes/restaurant/game/store.gd")
var washed:=0
var dishes:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	var dish:=Menu.item_id(g.dish)
	var source:="raw" if dish==I.BEEF_WRAP_DISH else "cap" if dish==I.MUSHROOM_WRAP_DISH else "hen"
	var stove:=find_kind("stove");var grill:=find_kind("grill");var board:=find_kind("board")
	var pass_id:=find_kind("counter")
	dishes[g.dish]=dishes.get(g.dish,0)+1
	return [action("order",g.table),action("use",find_kind("rice")),action("use",stove),
		action("use",find_kind(source)),action("use",board),action("work",board,Menu.rules(1).chop_time+DT),
		action("use",find_kind("rack")),action("bake",stove),action("use",stove),action("use",find_kind("wrap")),action("use",pass_id),
		action("use",board),action("use",grill),action("use",pass_id),action("bake",grill),action("use",grill),action("serve",g.table)]
func clean_plate(p:int,id:int):
	washed+=1;super.clean_plate(p,id)
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,10)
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
		print("SOLO WRAP ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==4 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==21 and r.s.missed==0 and dishes.size()==3 and washed>0,"all 21 real orders")
	var path:="user://wrap-course10-test-%d/"%OS.get_process_id()
	var store:=Store.new(path)
	store.finish(r.s)
	var record:Dictionary=Store.new(path).profile.lesson_records.get("12",{})
	check(record.get("chapter",0)==10 and record.get("days",0)==4 and record.get("served",0)==21,"actual stable stop12 saved")
	check(Store.new(path).profile.wins==0,"career unchanged")
	store.finish(r.s);check(Store.new(path).profile.lesson_records.get("12",{})==record,"idempotent completion")
	print("SOLO WRAP ",checks," checks ",failures," failures, ",total_time,"s planned dishes=",dishes," wash tasks=",washed)
	quit(int(failures>0))
