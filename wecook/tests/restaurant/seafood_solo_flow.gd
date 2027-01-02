extends "res://tests/restaurant/finale_service_flow.gd"
## Real four-day travel/hand/processing budget, no food or guest injection.
const Store:=preload("res://modes/restaurant/game/store.gd")
var soup:bool="--soup" in OS.get_cmdline_user_args()
var washed:=0
var dishes:Dictionary={}
func make_pizza(_p:int,g:Dictionary)->Array:
	if soup:return make_soup(g)
	var crab:bool=g.dish==Menu.key(I.STEAMED_CRAB_DISH)
	var rinse:=find_kind("rinse")
	var board:=find_kind("board")
	var side:=int(r.s.served)%2
	var steam:=find_kind("steam",side)
	var a:=[action("order",g.table),action("use",find_kind("dirty_crab" if crab else "dirty_lobster")),action("use",rinse),action("work",rinse,Menu.State.FoodRules.RINSE_TIME+DT),action("use",rinse)]
	if crab:a.append_array([action("use",board),action("work",board,Menu.rules(4).chop_time+DT),action("use",board)])
	a.append_array([action("use",steam),action("use",find_kind("rack")),action("bake",steam),action("use",steam),action("serve",g.table)])
	dishes[g.dish]=dishes.get(g.dish,0)+1
	return a
func clean_plate(p:int,id:int):
	washed+=1
	super.clean_plate(p,id)
func run():
	r=Rules.new(1,"quick",0,0,0,1,"standard",12,12 if soup else 9)
	var spawn:=Rules.Layout.SPAWNS.slice(0,1)
	for day in range(1,5):
		if day>1:check(r.advance(spawn)=="准备开店","advance day")
		check(r.advance(spawn)=="开始营业","start solo day")
		occupied=Map.occupied(r.s.stations)
		positions=[spawn[0],Vector2i.ZERO];claimed.clear();cleaning.clear();queues=[[],[]];active=[{},{}]
		var before:int=r.s.served
		for step in 4500:
			r.tick(DT)
			if r.s.phase!="open" or failures>0:break
			step_actor(0)
		total_time+=r.s.elapsed
		print("SOLO SEAFOOD ",day," ",r.s.elapsed," ",r.s.served-before,"/",r.s.total," missed=",r.s.missed)
		check(r.s.phase==("won" if day==4 else "summary"),"daily result")
		check(r.s.served-before==r.s.total,"all solo orders served")
		if failures>0:break
	check(r.s.served==(22 if soup else 20) and r.s.missed==0 and dishes.size()==(3 if soup else 2) and washed>0,"all twenty real orders")
	# Complete the actual four-day rule run, then persist and reload
	# its completion through the same profile store used by the UI.
	var path:="user://seafood-course12-test/" if soup else "user://seafood-course9-test/"
	var store:=Store.new(path)
	store.finish(r.s)
	var record:Dictionary=Store.new(path).profile.lesson_records.get("14" if soup else "11",{})
	check(record.get("chapter",0)==(12 if soup else 9) and record.get("days",0)==4 and record.get("served",0)==(22 if soup else 20),"actual course completion saved under stable stop11")
	check(Store.new(path).profile.wins==0,"career record unaffected")
	store.finish(r.s)
	check(Store.new(path).profile.lesson_records.get("14" if soup else "11",{})==record,"repeated completion idempotent")
	print("SOLO SEAFOOD ",checks," checks ",failures," failures, ",total_time,"s planned dishes=",dishes," wash tasks=",washed)
	quit(int(failures>0))

func make_soup(g:Dictionary)->Array:
	var id:=Menu.item_id(g.dish)
	var clam:=id==I.CLAM_SOUP_DISH
	var squid:=id==I.GRILLED_SQUID_DISH
	var machine:=find_kind("soup" if clam else "seafood_grill")
	var a:=[action("order",g.table),action("use",find_kind("dirty_clam" if clam else "squid_raw" if squid else "scallop_raw"))]
	if clam:a.append_array([action("use",find_kind("rinse")),action("work",find_kind("rinse"),Menu.State.FoodRules.RINSE_TIME+DT),action("use",find_kind("rinse"))])
	if squid:a.append_array([action("use",find_kind("board")),action("work",find_kind("board"),Menu.rules(4).chop_time+DT),action("use",find_kind("board"))])
	a.append_array([action("use",machine),action("use",find_kind("rack")),action("bake",machine),action("use",machine),action("serve",g.table)])
	dishes[g.dish]=dishes.get(g.dish,0)+1
	return a
