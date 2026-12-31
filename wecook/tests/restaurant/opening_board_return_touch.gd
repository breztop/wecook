extends "res://tests/restaurant/opening_recovery_touch.gd"
## New beginner recovery: the three full counters must not conceal a
## currently legal, empty chopping board. All items are obtained by touch.
var baseline:=false
var recovered:=false
var reused:=false

func meal(table:int,blocked:bool,show:bool):
	var lettuce:=station("lettuce")
	var board:=station("board")
	var rack:=station("rack")
	var sink:=station("sink")
	var raw:=Menu.key(Menu.I.LETTUCE)
	var cut:=Menu.key(Menu.I.CUT_LETTUCE)
	await present(table,"点餐","order" if show else "")
	use(table)
	if blocked:
		var counters:Array=[]
		for i in state.stations.size():
			if state.stations[i].kind=="counter":counters.append(i)
		check(counters.size()==3,"three genuine original counters")
		for id in counters:
			use(lettuce);use(id)
			check(state.stations[id].item==raw and state.hands[0]=="","actual raw staged on counter")
		use(lettuce);use(board);hold_work(board,Menu.rules(2).chop_time);use(board)
		check(state.stations[board].item=="" and state.hands[0]==cut and state.stock==4,"actual empty board, held cut lettuce")
		for id in counters:check(Rules.Cooking.simulate(state,state.stations[id],cut).is_empty(),"every real occupied counter rejects lettuce")
		var legal:=Rules.Cooking.simulate(state,state.stations[board],cut)
		check(not legal.is_empty() and legal.hand=="" and legal.item==cut,"real shared board accepts chopped lettuce")
		check(aim_cell(state.stations[board].cell,board),"same actual view and board aim")
		var plan:=Tutorial.service_step(state)
		print("OPENING ACTUAL BLOCKED BOARD counters=",counters," board=",board," stock=",state.stock," plan=",plan," legal=",legal)
		if baseline:await present(-1,"查看手中食材","blocked_before")
		else:await present(board,"放回砧板","blocked_after")
		use(board)
		check(state.hands[0]=="" and state.stations[board].item==cut,"actual return, no ingredient discarded")
		recovered=true
	else:
		var staged:=-1
		for i in state.stations.size():
			if state.stations[i].kind=="counter" and state.stations[i].item==raw:staged=i;break
		if staged>=0:
			await present(staged,"取回空桌生菜","reuse_staged")
			use(staged);reused=true
		else:
			await present(lettuce,"取生菜")
			use(lettuce)
		await present(board,"砧板")
		use(board)
		await present(board,"长按交互键")
		hold_work(board,Menu.rules(2).chop_time)
	await present(rack,"取净盘","plate" if show else "")
	use(rack);await present(board,"装盘")
	use(board)
	check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH),"actual canonical salad")
	await present(table,"上菜","serve" if show else "")
	use(table);delivered+=1
	check(state.hands[0]=="","actual serving")
	var dirty:=dirty_table()
	if dirty<0:return
	await present(dirty,"收脏盘","collect" if show else "")
	use(dirty);await present(sink,"放入水槽");use(sink)
	await present(sink,"长按交互键清洗","wash" if show else "")
	var before:int=state.stock
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","actual plate recovery")
	progress();washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate()
	root.add_child(game)
	game.ui.touch_enabled=true
	var path:="user://opening-course1-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var legacy:=Store.new(path)
	# Existing v7 profile fixture, before optional lesson_records.
	check(legacy.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85}}),"legacy v7 fixture")
	saves=Store.new(path)
	check(saves.profile.best==6 and saves.profile.wins==2 and saves.profile.lesson_records.is_empty(),"old profile preserves values and initializes optional records")
	# Prior lesson9 record is a storage fixture, not a second played run.
	var previous:={"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"9":{"chapter":7,"days":4,"served":22},"10":{"chapter":8,"days":4,"served":18},"11":{"chapter":9,"days":4,"served":20},"12":{"chapter":10,"days":4,"served":21}}
	saves.profile.lesson_records=previous.duplicate(true)
	check(saves.write("profile",saves.profile),"prior stable record fixture")
	game.store=saves
	game.ui.store=saves
	game.begin(1,{"mode":"quick","chapter":1})
	game.set_physics_process(false)
	state=game.rules.s
	await process_frame;await process_frame
	await placement()
	for day in range(1,4):
		check(state.phase=="prep" and state.day==day and state.stock==4,"true next day clean plate reset")
		progress()
		var start:Button=game.ui._hud_shop.find_children("*","Button",true,false)[0]
		start.pressed.emit()
		check(state.phase=="open" and state.total==2 and Rules.Day.interval(state)==[30.0,24.0,18.0][day-1],"same actual day count and arrival spacing")
		await process_frame
		for n in 2:
			var table:=customer()
			if table<0:quit(1);return
			await meal(table,day==1 and n==0,day==1 and n==0)
		for i in 900:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary") and state.served==day*2 and state.missed==0,"actual day complete")
		game.screen()
		await process_frame
		check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("课程进度：%d/6"%state.served)),"actual summary shows cumulative target")
		await capture(output_dir,"summary%d"%day)
		if day<3:
			check(not Store.new(path).profile.lesson_records.has("0"),"partial day does not save completion")
			game.command("advance")
	var reloaded:=Store.new(path)
	var record:Dictionary=reloaded.profile.lesson_records.get("0",{})
	check(record=={"chapter":1,"days":3,"served":6},"actual final game.screen saves stable stop0")
	for k in previous:check(reloaded.profile.lesson_records.get(k)==previous[k],"prior lesson unchanged "+k)
	check(reloaded.profile.wins==2 and reloaded.profile.best==6 and reloaded.profile.timed_records.get("10/1/2")==85,"old career and prior course records unchanged")
	game.screen();saves.finish(state)
	check(Store.new(path).profile.lesson_records.get("0")==record,"completion idempotent")
	game.ui.tutorial_chapter=1
	game.ui.store=reloaded
	game.ui.quick()
	await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 6/6")),"actual reopened course menu displays completed six")
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("每天2客 · 共3天 · 6份沙拉")),"first lesson brief explicitly explains daily goal")
	await capture(output_dir,"completed")
	check(delivered==6 and washed==6 and recovered and reused,"all six actual dishes and washes, reused staged raw")
	print("OPENING BOARD RETURN TOUCH ",checks," checks ",errors," failures served=",delivered," washes=",washed," baseline=",baseline)
	game.queue_free()
	await process_frame
	# Let the normal mixer process the freed scene before quitting the test
	# process, rather than retaining playback objects at OS shutdown.
	await create_timer(.25).timeout
	await process_frame
	quit(int(errors>0))
