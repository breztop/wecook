extends "res://tests/restaurant/burger_touch_service.gd"
## Actual two plated recipes staged simultaneously and reverse acceptance
## of two real customer orders, including full three-day touch replay.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Burger:=Tutorial.BurgerLesson
var baseline:=false
var deadline_checked:=false
var closing_washes:=0

func _wash():
	var table:=dirty_table()
	if table<0:return
	use(table)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	if state.guests.all(func(g):return g.state!="wait") or state.stock<=1:
		await present(sink,"长按交互键清洗","wash" if washed==0 else "")
	var before:int=state.stock
	hold_work(sink,Menu.rules(0).wash_time)
	if state.phase!="open" and state.stock==before:
		check(state.stations[sink].item=="dirty","real wash interrupted by closing")
		closing_washes+=1;return
	check(state.stock==before+1 and state.stations[sink].item=="","real clean plate restored")
	washed+=1

func _staged_advice(id:int,token:String,name:String):
	if not baseline:
		await present(id,token,name)
		return
	# The old staged-dish string also contains a missing bitmap glyph
	# ("给"). Record that baseline visual defect without aborting the
	# real negative-control run.
	game.room.draw(state,0);game.ui.update(state,game.contexts())
	check(Burger.step(state).get("target",-1)==id and game.ui.gameplay.get_node("Layout/LessonCoach/Text").text.contains(token),"baseline actual staged target and HUD")
	check(not ThemeRes.default_font.has_char("给".unicode_at(0)) and game.ui.gameplay.get_node("Layout/LessonCoach/Text").text.contains("给"),"baseline staged hint has a missing glyph")
	check(game.room.opening_service_guide.visible and game.room.opening_service_guide.position.is_equal_approx(Map.world(state.stations[id].cell)),"baseline pooled target is visible")
	await capture(output_dir,name)

func _mixed_staged():
	var first:=customer()
	if first<0:return
	# Wait for a different seated guest without accepting the first.
	var second:=-1
	for i in 900:
		for g in state.guests:
			if g.state=="order" and g.table!=first:second=g.table;break
		if second>=0:break
		game.rules.tick(.1)
	check(second>=0,"second actual seated guest")
	if second<0:return
	var older:Dictionary=state.guests[state.stations[first].guest]
	var later:Dictionary=state.guests[state.stations[second].guest]
	check(older.dish=="deluxe" and later.dish=="burger","different actual daily orders")
	use(second);_tick(12.0);use(first)
	check(later.left<older.left,"actual later arrival now has earlier accepted deadline")
	# The production admission cap is two outstanding guests for a solo
	# lesson. Finish this reversed pair before admitting the remaining guests.
	var classic_counter:=station("counter",1)
	var cheese_counter:=station("counter")
	await _make_base(false,true)
	use(classic_counter)
	check(state.stations[classic_counter].item=="burger","real classic burger staged")
	await _make_base(true)
	# The ordinary guide may correctly suggest serving the classic in hand;
	# deliberately assemble the other legal order for the staging exercise.
	use(cheese_counter)
	check(state.hands[0]=="deluxe","actual deluxe assembled")
	use(cheese_counter)
	check(state.stations[cheese_counter].item=="deluxe" and state.hands[0]=="","both completed recipes really staged")
	var stock:int=state.stock
	_tick(maxf(0.0,later.left-12.0))
	check(later.state=="wait" and older.state=="wait" and later.left>10 and later.left<=12.1 and later.left<older.left,"actual urgent staged deadline")
	check(state.stock==stock and state.stations[classic_counter].item=="burger" and state.stations[cheese_counter].item=="deluxe","no synthetic or altered inventory")
	var plan:=Burger.step(state)
	print("BURGER ACTUAL STAGED DEADLINES classic=",later.left," deluxe=",older.left," target=",plan," classic_counter=",classic_counter," cheese_counter=",cheese_counter)
	if baseline:
		await _staged_advice(cheese_counter,"取交接桌的芝士汉堡","deadline_before")
	else:
		await _staged_advice(classic_counter,"取交接桌的原味汉堡","deadline_after")
	use(classic_counter)
	check(state.hands[0]=="burger","actual urgent classic collected")
	use(first)
	check(state.hands[0]=="burger" and older.state=="wait","wrong completed recipe rejected")
	wrong_rejected=true
	await _serve(second,"urgent_classic")
	await _staged_advice(cheese_counter,"取交接桌的芝士汉堡","remaining_deluxe")
	use(cheese_counter);await _serve(first,"correct_deluxe")
	await _wash();await _wash()
	for n in 2:
		var table:=customer()
		if table<0:return
		use(table)
		var g:Dictionary=state.guests[state.stations[table].guest]
		var wants:bool=g.dish=="deluxe"
		await _make_base(wants)
		if wants:
			use(cheese_counter)
			check(state.hands[0]=="deluxe","actual remaining deluxe assembled")
		await _serve(table);await _wash()
	deadline_checked=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://burger-course4-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"11":{"chapter":9,"days":4,"served":20}}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior course/career fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":4})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor");use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual decor")
	for day in range(1,4):
		if day>1:game.command("advance")
		check(state.phase=="prep" and state.day==day and state.stock==4,"actual prep and stock reset")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,4,5][day-1] and Rules.Day.interval(state)==[30.0,27.0,27.0][day-1] and Rules.Day.patience(state)==[160.0,160.0,150.0][day-1],"same solo schedule and patience")
		var today:=0
		if day==2:await _mixed_staged();today=4
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			var wants_cheese:bool=guest.dish=="deluxe"
			var recover:bool=day==1 and today==0
			if recover:await _recover()
			await _make_base(wants_cheese,false,recover)
			if wants_cheese:await _finish_cheese()
			await _serve(table);await _wash();today+=1
		for i in 1600:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary") and today==state.total and state.missed==0,"actual day completed")
		game.screen();await process_frame
		if day<3:check(not Store.new(path).profile.lesson_records.has("3"),"partial day not saved as completion")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("3")=={"chapter":4,"days":3,"served":13},"actual final game screen saved stop3")
	for key in records:check(reloaded.profile.lesson_records.get(key)==records[key],"prior stable record unchanged "+key)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=4;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 13/13")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==13 and served_count==13 and washed>=12 and washed+closing_washes==13 and normal>0 and deluxe>0 and wrong_rejected and pan_recovered and staged_beef and deadline_checked,"all thirteen real dishes and plate handling")
	print("BURGER STAGED DEADLINE TOUCH ",checks," checks ",errors," failures classic=",normal," deluxe=",deluxe," washes=",washed," closing=",closing_washes," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
