extends "res://tests/restaurant/opening_service_guide_touch.gd"
## All six customers via actual touch interactions and canonical cooking;
## legal adjacent poses isolate controls. Walking is separately exercised by LAN.
const Store:=preload("res://modes/restaurant/game/store.gd")
var washed:=0
var delivered:=0
var saves:Store

func progress():
	game.room.draw(state,0)
	game.ui.update(state,game.contexts())
	check(game.ui.balance.text=="净盘 %d/%d"%[state.stock,state.plates],"visible actual clean plate inventory")
	check(game.ui.served_count.text=="已服务 %d/6"%state.served,"visible actual course target")
	check(game.ui.balance.get_theme_color("font_color")==Color("b94937") if state.stock==0 else game.ui.balance.get_theme_color("font_color")==game.ui.INK,"actual empty inventory warning and normal recovery")
	TranslationServer.set_locale("en")
	game.ui.update(state,game.contexts())
	check(game.ui.balance.text=="Plates %d/%d"%[state.stock,state.plates],"English stock status")
	check(game.ui.served_count.text=="Served %d/6"%state.served,"English target status")
	TranslationServer.set_locale("zh_CN")
	game.ui.update(state,game.contexts())

func placement():
	var decor:=station("decor")
	var original:Vector2i=state.stations[decor].cell
	use(decor)
	check(state.moving[0]==decor,"actual touch pickup")
	check(aim_cell(original),"aim original for cancellation")
	tap(game.controls.touch)
	check(state.moving[0]==-1 and state.stations[decor].cell==original and not state.get("tutorial_placed",false),"real cancellation does not falsely complete")
	game.room.draw(state,0)
	check(game.room.opening_decor_guide.visible,"source after cancel")
	use(decor)
	var blocked:Vector2i=state.stations[station("table")].cell
	check(aim_cell(blocked),"aim occupied target")
	check(game.room.placement_state(0,state,blocked)==game.room.Placement.BLOCKED,"real blocked placement")
	tap(game.controls.touch)
	check(state.moving[0]==decor and state.stations[decor].cell==original,"blocked touch preserves original")
	game.room.draw(state,0)
	var destination:=Map.grid(game.room.opening_destination_guide.position)
	check(aim_cell(destination),"aim legal suggestion")
	game.room.draw(state,0)
	game.ui.update(state,game.contexts())
	await capture(output_dir,"placement")
	tap(game.controls.touch)
	check(state.moving[0]==-1 and state.stations[decor].cell==destination and state.tutorial_placed,"true floral placement")
	check(Map.accessible(state.stations,game.room.player_cells(state)),"all actual routes preserved")
	game.room.draw(state,0)
	game.ui.update(state,game.contexts())
	await capture(output_dir,"ready")

func exhaust_and_return():
	var rack:=station("rack")
	var counters:Array=[]
	for i in state.stations.size():
		if state.stations[i].kind=="counter":counters.append(i)
	check(counters.size()==3 and state.stock==4,"starter has three counters and four plates")
	for c in counters:
		use(rack);progress()
		use(c)
		check(state.stations[c].item=="plate" and state.hands[0]=="","real plate staged")
	use(rack);progress()
	check(state.stock==0 and state.hands[0]=="plate","all four plates genuinely out of rack")
	check(state.stations.filter(func(m):return m.kind=="counter" and m.item=="plate").size()==3,"all three counters genuinely occupied")
	var old_plan:=Tutorial.service_step(state)
	print("OPENING ACTUAL EXHAUST plan=",old_plan," stock=",state.stock," actual rack return=",Rules.Cooking.simulate(state,state.stations[rack],"plate"))
	# Keep baseline runnable through all meals: the old marker is wrong,
	# but the real legal rack return is still executed below.
	await present(rack,"放回盘架","exhausted")
	# Test live layouts in both mobile aspect ratios and both languages.
	for size in [Vector2i(844,390),Vector2i(1560,720)]:
		root.size=size
		for locale in ["zh_CN","en"]:
			TranslationServer.set_locale(locale)
			game.ui.update(state,game.contexts())
			await process_frame;await process_frame
			var top:Control=game.ui.balance.get_parent().get_parent()
			check(Screen.safe_rect(game.ui.root).encloses(top.get_global_rect()),"top tickets inside safe area "+locale)
			check(game.ui.balance.get_parent().get_global_rect().encloses(game.ui.balance.get_global_rect()),"stock ticket text stays in card")
			layout_ok()
	TranslationServer.set_locale("zh_CN")
	root.size=Vector2i(1200,675)
	await process_frame;await process_frame
	game.ui.update(state,game.contexts())
	use(rack);progress()
	check(state.stock==1 and state.hands[0]=="","return restored exactly one real clean plate")
	await present(station("lettuce"),"取生菜","recovered")

func meal(table:int,exhausted:bool,show:bool,accepted:=false):
	var lettuce:=station("lettuce")
	var board:=station("board")
	var rack:=station("rack")
	var sink:=station("sink")
	if not accepted:
		await present(table,"点餐","order" if show else "")
		use(table)
	if exhausted:await exhaust_and_return()
	await present(lettuce,"取生菜","source" if show else "")
	use(lettuce)
	await present(board,"砧板")
	use(board)
	await present(board,"长按交互键","chop" if show else "")
	hold_work(board,Menu.rules(2).chop_time)
	var staged:=-1
	for i in state.stations.size():
		if state.stations[i].kind=="counter" and state.stations[i].item=="plate":staged=i;break
	await present(staged if staged>=0 else rack,"净盘","plate" if show else "")
	var before:int=state.stock
	use(staged if staged>=0 else rack);progress()
	check(state.stock==before-int(staged<0),"staged plate vs rack inventory")
	await present(board,"装盘")
	use(board)
	check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH),"actual shared salad")
	await present(table,"上菜","serve" if show else ("priority" if accepted and state.guests.filter(func(g):return g.state=="wait").size()==2 else ""))
	use(table);delivered+=1
	check(state.hands[0]=="","actual serving")
	var dirty:=dirty_table()
	if dirty<0:return
	progress()
	if not state.guests.any(func(g):return g.state=="wait"):await present(dirty,"收脏盘","collect" if show else "")
	use(dirty)
	await present(sink,"放入水槽")
	use(sink)
	if not state.guests.any(func(g):return g.state=="wait"):await present(sink,"长按交互键清洗","wash" if show else "")
	before=state.stock
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","actual washing restored plate")
	progress()
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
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
	var previous:={"chapter":9,"days":4,"served":20}
	saves.profile.lesson_records["11"]=previous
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
		if day==3:
			# Two guests actually arrive. Greet the newer table first and
			# delay the older table; the accepted service deadlines reverse.
			for tick in 500:
				if state.guests.filter(func(g):return g.state=="order").size()==2:break
				game.rules.tick(.1)
			var seated:Array=state.guests.filter(func(g):return g.state=="order")
			check(seated.size()==2,"two real day-three guests seated")
			if seated.size()!=2:quit(1);return
			var first:int=seated[0].table
			var second:int=seated[1].table
			use(second)
			for tick in 80:game.rules.tick(.1)
			use(first)
			check(seated[1].state=="wait" and seated[0].state=="wait" and seated[1].left<seated[0].left,"actual accepted deadlines reverse spawn order")
			print("ORDER PRIORITY actual deadline first=",seated[0].left," second=",seated[1].left," tables=",first,"/",second)
			await meal(second,false,false,true)
			await meal(first,false,false,true)
		else:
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
	check(reloaded.profile.lesson_records.get("11")==previous and reloaded.profile.wins==2 and reloaded.profile.best==6 and reloaded.profile.timed_records.get("10/1/2")==85,"old career and prior course records unchanged")
	game.screen();saves.finish(state)
	check(Store.new(path).profile.lesson_records.get("0")==record,"completion idempotent")
	game.ui.tutorial_chapter=1
	game.ui.store=reloaded
	game.ui.quick()
	await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 6/6")),"actual reopened course menu displays completed six")
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("每天2客 · 共3天 · 6份沙拉")),"first lesson brief explicitly explains daily goal")
	await capture(output_dir,"completed")
	check(delivered==6 and washed==6,"all six actual dishes and washes")
	print("OPENING RECOVERY TOUCH ",checks," checks ",errors," failures served=",delivered," washes=",washed)
	game.queue_free();await process_frame;quit(int(errors>0))
