extends "res://tests/restaurant/pasta_touch_service.gd"
## Complete four-day touch replay with actual cut topping handoff.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Pasta:=Tutorial.PastaLesson
var baseline:=false
var staged_recovered:=false

func _chop_stage(source:String,id:int):
	var board:=station("board")
	use(station(source));use(board)
	hold_work(board,Menu.rules(7).chop_time)
	use(board)
	check(Menu.item_id(state.hands[0]) in Menu.State.PAN_FOOD,"actual chopped topping")
	use(id)
	check(Menu.item_id(state.stations[id].item) in Menu.State.PAN_FOOD,"actual staged chopped topping")

func _staged_topping(guest:Dictionary):
	var first:=station("counter")
	var second:=station("counter",1)
	var grill:=station("grill")
	var wrong_source:="cap" if _source(guest.dish)!="cap" else "raw"
	_chop_stage(wrong_source,first)
	_chop_stage(_source(guest.dish),second)
	_boil()
	check(state.hands[0]=="" and state.stations[grill].item==Menu.key(Menu.I.SKILLET),"free hands and actual empty grill")
	var take:=Rules.Cooking.simulate(state,state.stations[second],"")
	var load:=Rules.Cooking.simulate(state,state.stations[grill],take.hand)
	check(not take.is_empty() and not load.is_empty() and load.hand=="","canonical staged take and pan load")
	print("PASTA ACTUAL STAGED TOPPING order=",guest.dish," left=",guest.left," wrong=",state.stations[first].item," correct=",state.stations[second].item," first=",first," second=",second," baseline_plan=",Pasta.step(state))
	if baseline:
		await present(station(_source(guest.dish)),"取标记食材","staged_before")
	else:await present(second,"取交接桌已切配料","staged_after")
	use(second)
	check(state.stations[second].item=="" and state.hands[0]==take.hand,"actual matching cut topping retrieved")
	if baseline:
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(Pasta.step(state).get("target",-1)!=grill,"baseline has no specific held topping pan guide")
		await capture(output_dir,"load_before")
	else:await present(grill,"已切配料放入空煎锅","load_after")
	use(grill)
	check(state.stations[grill].item==load.item,"actual pan load")
	_ready("stove")
	use(station("rack"));use(station("stove"))
	_ready("grill")
	await present(grill,"加入热配料","actual_cooked_topping")
	use(grill)
	check(state.hands[0]==guest.dish and Menu.item_id(state.stations[first].item) in Menu.State.PAN_FOOD,"actual finished order, wrong topping retained")
	staged_recovered=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://pasta-course7-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"11":{"chapter":9,"days":4,"served":20}}
	check(Store.new(path).write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":7})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual prep")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,6,7][day-1] and Rules.Day.interval(state)==[44.0,40.0,36.0,34.0][day-1] and Rules.Day.patience(state)==[170.0,165.0,160.0,155.0][day-1],"unchanged daily schedule")
		var today:=0
		if day==4:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			var tomato:Dictionary=waits.filter(func(g):return g.dish==Menu.key(Menu.I.TOMATO_PASTA_DISH))[0]
			var beef:Dictionary=waits.filter(func(g):return g.dish==Menu.key(Menu.I.BEEF_PASTA_DISH))[0]
			await _wrong_and_merge(tomato,beef);today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn("stove",_source(guest.dish))
			if day==3 and today==0:await _burn("grill",_source(guest.dish))
			if day==2 and today==0:await _staged_topping(guest)
			else:await _normal(guest,day==2)
			await _serve(guest,"mushroom_target" if guest.dish==Menu.key(Menu.I.MUSHROOM_PASTA_DISH) else "")
			if day==2 and today==0:
				use(station("counter"));use(station("trash"))
				check(state.hands[0]=="" and state.stations[station("counter")].item=="","unneeded topping deliberately cleared after service")
			await _clean()
			today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"all daily guests")
		game.screen();await process_frame
		if day<4:check(not Store.new(path).profile.lesson_records.has("9"),"partial days not saved")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("9")=={"chapter":7,"days":4,"served":22},"actual stable stop9 saved")
	for k in records:check(reloaded.profile.lesson_records.get(k)==records[k],"previous stable record unchanged "+k)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=7;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 22/22")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==22 and served_count==22 and counts.size()==3 and washed>0 and wrong_rejected and wrong_staged and merged and reused and preserved_used and pot_recovered and pan_recovered and staged_recovered,"all 22 actual dishes, preservation, merge and both recovery paths")
	print("PASTA STAGED TOPPING TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," dishes=",counts," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
