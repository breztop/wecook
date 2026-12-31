extends "res://tests/restaurant/fresh_salad_touch.gd"
## Three real days, with a deliberately batched two-plate return on day3.
## Only legal adjacent poses are used; continuous walking is tested via LAN.
const Store:=preload("res://modes/restaurant/game/store.gd")
var baseline:=false
var batch_done:=false

func _wash():
	if state.day!=3 or mixed_tested:
		await super._wash()
		return
	# The inherited mixed-order exercise serves two different meals, then
	# asks to wash each. We instead use actual legal counter stacking once.
	if batch_done:return
	var pass_id:=station("counter",1)
	var sink:=station("sink")
	var initial_stock:int=state.stock
	check(state.stations[pass_id].item=="","real service counter initially empty")
	for n in 2:
		var table:=dirty_table()
		if table<0:return
		if n==1:await present(table,"餐桌有脏盘") # seat-clearing still has priority
		use(table)
		check(state.hands[0]=="dirty" and state.hand_units[0]==1,"actual single dirty plate collected")
		use(pass_id)
		check(state.hands[0]=="" and state.stations[pass_id].item=="dirty" and state.stations[pass_id].units==n+1,"actual counter dirty stack merges one plate at a time")
	check(state.stock==initial_stock and state.stations[sink].item=="","no synthetic wash or change in inventory")
	check(not state.stations.any(func(m):return m.kind=="table" and m.item=="dirty"),"actual dirty plates are no longer on tables")
	var legal:=Rules.Cooking.simulate(state,state.stations[pass_id],"")
	check(legal.get("hand","")=="dirty" and legal.get("hand_units",0)==2,"canonical hand plan retrieves the whole stack")
	var decision:=Tutorial.service_step(state)
	print("FRESH ACTUAL STACK target=",decision," legal retrieval=",legal," stock=",state.stock)
	if baseline:
		check(decision.is_empty(),"baseline confirms missing real counter target")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"baseline has no pooled guide")
		await capture(output_dir,"stack_before")
	else:
		await present(pass_id,"交接桌上有脏盘","stack_after")
	use(pass_id)
	check(state.hands[0]=="dirty" and state.hand_units[0]==2 and state.stations[pass_id].item=="","one actual action retrieves stacked two and clears pass")
	await present(sink,"放入水槽","stack_held")
	use(sink)
	check(state.stations[sink].units==2 and state.hands[0]=="","actual basin holds both dirty plates")
	await present(sink,"长按交互键清洗","stack_sink")
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==initial_stock+1 and state.stations[sink].item=="dirty" and state.stations[sink].units==1,"first genuine wash restores one plate")
	await present(sink,"长按交互键清洗","stack_one")
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==initial_stock+2 and state.stations[sink].item=="","second genuine wash restores second plate")
	game.room.draw(state,0);game.ui.update(state,game.contexts())
	await capture(output_dir,"stack_restored")
	dirty_cycles+=2
	batch_done=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://fresh-course2-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	# Persistence fixtures for already completed neighbouring lessons and career
	# data; only the new lesson2 record is earned by the live run below.
	var zero:={"chapter":1,"days":3,"served":6}
	var eleven:={"chapter":9,"days":4,"served":20}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":{"0":zero,"11":eleven}}),"existing profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":2})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	var origin:Vector2i=state.stations[decor].cell
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=origin+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed and state.stations[decor].cell!=origin,"actual legal decor movement")
	for day in range(1,4):
		if day>1:game.command("advance")
		check(state.phase=="prep" and state.day==day and state.stock==4,"real prep and plate restore")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open control")
		start.pressed.emit();await process_frame
		check(state.total==[3,3,4][day-1] and Rules.Day.interval(state)==[35.0,31.0,24.0][day-1] and Rules.Day.patience(state)==[160.0,155.0,150.0][day-1],"preserved real schedule and patience")
		check(Map.blocks(state.stations[station("sink")]).size()==2,"actual two-cell sink")
		if day==1:await capture(output_dir,"prep_open")
		var today:=0
		if day==3:today=await _mixed_orders()
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			await _meal(table);today+=1
		for i in 1200:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary") and state.missed==0 and today==state.total,"actual day served all")
		game.screen();await process_frame
		if day<3:check(not Store.new(path).profile.lesson_records.has("1"),"partial day not stored as completion")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("1")=={"chapter":2,"days":3,"served":10},"actual game screen stores full new lesson under stable stop1")
	check(reloaded.profile.lesson_records.get("0")==zero and reloaded.profile.lesson_records.get("11")==eleven and reloaded.profile.wins==2 and reloaded.profile.best==6 and reloaded.profile.timed_records.get("10/1/2")==85,"prior neighbouring courses and career untouched")
	game.ui.store=reloaded;game.ui.tutorial_chapter=2;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 10/10")),"reopened course actual stored completion")
	await capture(output_dir,"completed")
	check(state.served==10 and basic+tomato==10 and basic>0 and tomato>0 and reverse_tested and mixed_tested and batch_done and dirty_cycles==10,"all ten actual salads and washes with stacked pass recovery")
	print("FRESH RETURN TOUCH ",checks," checks ",errors," failures; lettuce=",basic," tomato=",tomato," washes=",dirty_cycles," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
