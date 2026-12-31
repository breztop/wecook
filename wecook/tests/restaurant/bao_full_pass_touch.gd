extends "res://tests/restaurant/bao_touch_service.gd"
const Store:=preload("res://modes/restaurant/game/store.gd")
const Bao:=Tutorial.BaoLesson
var baseline:=false
var full_pass_recovered:=false

func _mixed(pork:Dictionary,plain:Dictionary):
	var first:=station("counter")
	var second:=station("counter",1)
	var form:=station("bao_form")
	var steam:=station("steam")
	_knead();_proof()
	var roll:=station("bao_roll")
	await present(roll,"放擀皮台")
	use(roll);hold_work(roll,Menu.State.BAO_ROLL_TIME);use(roll);use(first)
	check(state.stations[first].item==Menu.key(Menu.I.BAO_WRAPPER),"actual staged wrapper")
	_knead();_proof();use(second)
	check(state.stations[second].item==Menu.key(Menu.I.BAO_PROOFED),"actual staged neutral dough")
	var board:=station("board")
	use(station("pork"));use(board)
	hold_work(board,Menu.rules(10).chop_time);use(board)
	var cut:=Menu.key(Menu.I.CUT_PORK)
	check(state.hands[0]==cut and state.stations[board].item=="" and state.stations[form].item=="","both passes occupied, cut pork held, actual free board/form")
	var return_plan:=Rules.Cooking.simulate(state,state.stations[board],cut)
	check(not return_plan.is_empty() and return_plan.hand=="" and return_plan.item==cut,"actual legal chopped pork return")
	check(Rules.Cooking.simulate(state,state.stations[first],cut).is_empty() and Rules.Cooking.simulate(state,state.stations[second],cut).is_empty(),"two occupied passes reject filling")
	print("BAO ACTUAL FULL PASS pork=",pork.left," plain=",plain.left," wrapper=",first," dough=",second," board=",board," form=",form," plan=",Bao.step(state))
	if baseline:
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(Bao.step(state).is_empty(),"baseline no legal recovery target")
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"baseline marker absent")
		print("BAO BASELINE FULL PASS HUD=",game.ui.gameplay.get_node("Layout/LessonCoach/Text").text)
		await capture(output_dir,"return_before")
	else:await present(board,"切肉先放回砧板","return_after")
	use(board)
	check(state.stations[board].item==cut and state.hands[0]=="","actual cut pork returned to board")
	print("BAO ACTUAL PRIORITY plan=",Bao.step(state)," pork=",pork.left," plain=",plain.left)
	if baseline:await present(second,"发酵完成，取面团去成形台","wrapper_before")
	else:await present(first,"先取面皮完成先到肉包订单","wrapper_after")
	use(first);await present(form,"放成形台");use(form)
	await present(board,"取交接台或砧板上的切肉","fill_recovered")
	use(board);use(form)
	check(state.stations[form].item==Menu.key(Menu.I.RAW_PORK_BAO),"actual older pork filled before plain")
	await present(form,"还未完成成形","form_unfinished")
	hold_work(form,.5);use(form)
	check(state.hands[0]=="","premature same-item take rejected")
	hold_work(form,Menu.State.BAO_FORM_TIME)
	await present(form,"成形已完成","form_finished")
	same_item_checked=true
	use(form);use(first)
	check(state.stations[first].item==Menu.key(Menu.I.RAW_PORK_BAO),"actual raw pork staged")
	use(second)
	full_pass_recovered=true
	await present(form,"做馒头","uncovered_order")
	use(form)
	# Start steaming the already-formed pork while working the new
	# plain dough. Real cooker/shape timers advance independently.
	use(first);use(steam)
	await present(form,"还未完成成形")
	hold_work(form,Menu.State.BAO_FORM_TIME)
	await present(form,"先取面点放空桌等待蒸制","parallel_form")
	use(form)
	check(state.hands[0]==Menu.key(Menu.I.RAW_MANTOU),"second dough actually shaped as mantou")
	await present(first,"先放空桌","busy_steam")
	use(first)
	check(state.stations[first].item==Menu.key(Menu.I.RAW_MANTOU),"actual staged second raw bun")
	use(station("rack"));use(second)
	_steam_ready()
	await _take_plate(true)
	use(plain.table)
	check(state.hands[0]==pork.dish,"wrong mantou table rejected")
	wrong_rejected=true
	await _serve(pork,"mixed_pork_target")
	await present(first,"成形已完成","next_mantou")
	use(first);use(steam)
	_steam_ready();await _take_plate()
	await _serve(plain,"mixed_mantou_target")
	await _wash();await _wash()
	pipeline=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://bao-course8-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"9":{"chapter":7,"days":4,"served":22},"11":{"chapter":9,"days":4,"served":20}}
	check(Store.new(path).write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":8})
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
		check(state.total==[3,4,5,6][day-1] and Rules.Day.interval(state)==[65.0,75.0,72.0,70.0][day-1] and Rules.Day.patience(state)==[220.0,215.0,205.0,200.0][day-1],"unchanged solo daily schedule")
		var today:=0
		if day==4:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			check(waits.size()==2 and waits[0].dish==Menu.key(Menu.I.PORK_BAO_DISH) and waits[1].dish==Menu.key(Menu.I.MANTOU_DISH),"actual older pork and later mantou orders")
			await _mixed(waits[0],waits[1]);today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var g:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn()
			await _normal(g,not same_item_checked and g.dish==Menu.key(Menu.I.PORK_BAO_DISH))
			today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"all daily guests")
		game.screen();await process_frame
		if day<4:check(not Store.new(path).profile.lesson_records.has("10"),"partial days not saved")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("10")=={"chapter":8,"days":4,"served":18},"actual stable stop10 saved")
	for k in records:check(reloaded.profile.lesson_records.get(k)==records[k],"old course unchanged "+k)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=8;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 18/18")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==18 and served_count==18 and washed==18 and mantou==11 and pork_bao==7 and pipeline and wrong_rejected and burned_recovered and stage_plate_used and same_item_checked and full_pass_recovered,"full eighteen actual buns and wash/recovery/pipeline")
	print("BAO FULL PASS TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," mantou=",mantou," pork=",pork_bao," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
