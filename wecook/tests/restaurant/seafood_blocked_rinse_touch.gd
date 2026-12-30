extends "res://tests/restaurant/seafood_touch_service.gd"
const Store:=preload("res://modes/restaurant/game/store.gd")
const Seafood:=Tutorial.SeafoodLesson
var baseline:=false
var blocked_recovered:=false

func _blocked_pair(first:Dictionary,second:Dictionary):
	var board:=station("board")
	var rinse:=station("rinse")
	var pass0:=station("counter")
	var pass1:=station("counter",1)
	var steam0:=station("steam")
	var steam1:=station("steam",1)
	var cut:=Menu.key(Menu.I.CUT_CRAB)
	var clean:=Menu.key(Menu.I.CRAB)
	await _prep(true);use(board)
	check(state.stations[board].item==cut and state.hands[0]=="","actual first cut crab staged on prep board")
	use(station("rack"));use(pass0);use(station("rack"));use(pass1)
	check(state.stations[pass0].item=="plate" and state.stations[pass1].item=="plate","both actual transfer tables occupied by clean plates")
	use(station("dirty_crab"));use(rinse);hold_work(rinse,Menu.State.FoodRules.RINSE_TIME)
	check(state.stations[rinse].item==clean and state.hands[0]=="","second actual rinsed crab, empty hand")
	var take:=Rules.Cooking.simulate(state,state.stations[rinse],"")
	check(take.get("hand","")==clean,"actual legal second crab take")
	var emptied:Dictionary=state.stations[rinse].duplicate();emptied.item=take.item
	check(Rules.Cooking.simulate(state,state.stations[board],clean).is_empty(),"occupied board rejects clean crab")
	check(Rules.Cooking.simulate(state,emptied,clean).is_empty(),"rinse will reject returned clean crab")
	check(Rules.Cooking.simulate(state,state.stations[pass0],clean).is_empty() and Rules.Cooking.simulate(state,state.stations[pass1],clean).is_empty(),"both full passes reject clean crab")
	check(Seafood._load(state,"steam",cut)>=0 and Seafood._load(state,"steam",clean)<0,"legal cut crab steamer, whole crab rejected")
	print("SEAFOOD ACTUAL BLOCKED RINSE first_left=",first.left," second_left=",second.left," board=",board," rinse=",rinse," plan=",Seafood.step(state))
	if baseline:await present(rinse,"取走再切配","blocked_before")
	else:await present(board,"砧板螃蟹已切好","blocked_after")
	use(board);await present(steam0,"螃蟹已切好");use(steam0)
	await present(rinse,"取走再切配","rinse_released")
	use(rinse);rinsed+=1
	await present(board,"放砧板切配","board_released");use(board)
	hold_work(board,Menu.rules(4).chop_time);use(board);chopped+=1
	check(state.hands[0]==cut,"actual second crab chopped after board released")
	use(steam1);_ready(0);await _plate(0);await _serve(first,"blocked_first_dish")
	_ready(1);await _plate(1);await _serve(second,"blocked_second_dish")
	await _wash();await _wash()
	blocked_recovered=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://seafood-course9-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"9":{"chapter":7,"days":4,"served":22},"10":{"chapter":8,"days":4,"served":18}}
	check(Store.new(path).write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":9})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual flower placement")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual day prep")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,5,6][day-1] and Rules.Day.interval(state)==[60.0,58.0,55.0,52.0][day-1] and Rules.Day.patience(state)==[185.0,180.0,175.0,170.0][day-1],"actual four-day schedule")
		var today:=0
		if day==3:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			check(waits.size()==2 and waits[0].dish!=waits[1].dish,"actual two different seafood orders")
			await _pair(waits[0],waits[1]);today=2
		while today<state.total and errors==0:
			if day==1 and today==1:
				var t1:=customer();use(t1);var t2:=customer();use(t2)
				var waits:Array=state.guests.filter(func(g):return g.state=="wait")
				check(waits.size()==2 and waits.all(func(g):return g.dish==Menu.key(Menu.I.STEAMED_CRAB_DISH)),"actual two waiting crabs")
				await _blocked_pair(waits[0],waits[1]);today+=2;continue
			var table:=customer()
			if table<0:break
			use(table)
			var g:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn()
			await _normal(g,today%2)
			today+=1
		for i in 2000:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"actual daily guests")
		game.screen();await process_frame
		if day<4:check(not Store.new(path).profile.lesson_records.has("11"),"partial lesson not saved")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("11")=={"chapter":9,"days":4,"served":20},"actual stable stop11 saved")
	for k in records:check(reloaded.profile.lesson_records.get(k)==records[k],"old record unchanged "+k)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=9;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 20/20")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==20 and served_count==20 and washed>0 and crab_count>0 and lobster_count>0 and rinsed==21 and chopped==crab_count+1 and stage_plate_used and burned and wrong_sink and wrong_table and parallel and blocked_recovered,"all twenty actual dishes and recovery/parallel")
	print("SEAFOOD BLOCKED RINSE TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," crab=",crab_count," lobster=",lobster_count," rinsed=",rinsed," chopped=",chopped," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
