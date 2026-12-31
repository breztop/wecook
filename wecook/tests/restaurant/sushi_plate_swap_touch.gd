extends "res://tests/restaurant/sushi_touch_service.gd"
## Actual complete sashimi exchange with a clean plate, then the same
## retained plate feeds the next dish in the normal full three-day course.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Sushi:=Tutorial.SushiLesson
var baseline:=false
var moved:=false
var closing_washes:=0

func _swap_sashimi():
	var pass_id:=station("counter")
	var plate:=Menu.key(Menu.I.PLATE)
	var fish:=Menu.key(Menu.I.FISH_PLATE)
	await _normal(false)
	use(pass_id);use(station("rack"))
	check(state.stations[pass_id].item==fish and state.hands[0]==plate,"actual staged completed sashimi and held clean plate")
	var before:int=state.stock
	var choice:=Rules.Cooking.simulate(state,state.stations[pass_id],plate)
	check(choice.get("hand","")==fish and choice.get("item","")==plate and choice.get("stock",-1)==before,"canonical direct plate swap retains plate and stock")
	var step:=Sushi.step(state)
	print("SUSHI ACTUAL PLATE SWAP staged=",pass_id," held=",state.hands[0]," target=",step," hint=",Tutorial.hint(state)," legal=",choice)
	if baseline:
		check(step.is_empty(),"old guide has no swap target")
		check(Tutorial.hint(state).contains("取走做好的料理"),"old generic pickup only")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"old swap marker absent")
		await capture(output_dir,"swap_before")
	else:
		await present(pass_id,"用净盘交换刺身","swap_after")
	use(pass_id)
	check(state.hands[0]==fish and state.stations[pass_id].item==plate and state.stock==before,"actual exchange preserves spare plate")
	moved=true

func _burn():
	var stove:=station("stove")
	var prep:=station("counter")
	_rice()
	# The extra plate we just left by exchanging the completed sashimi is
	# the actual next clean plate used; don't draw another from the rack.
	var stock:int=state.stock
	check(state.stations[prep].item=="plate","actual spare from exchange retained")
	use(prep);check(state.stock==stock and state.hands[0]=="plate","actual same plate reused")
	_tick(Menu.rules(5).boil_time+Menu.rules(5).burn_grace+.1)
	check(state.stations[stove].item==Menu.key(Menu.I.POT_BURNT),"real burn")
	use(stove);check(state.hands[0]=="plate","burnt pot cannot consume plate")
	await present(prep,"手中物品先放空桌","preserve_swap_plate");use(prep)
	await present(stove,"空手取出焦锅","burnt_pot");use(stove)
	await present(station("trash"),"保留空锅","trash");use(station("trash"))
	check(state.hands[0]==Menu.key(Menu.I.POT),"actual cookware retained")
	await present(stove,"将空锅放回煮饭台","return_pot");use(stove)
	check(state.stations[stove].item==Menu.key(Menu.I.POT) and state.stations[prep].item=="plate","actual spare for next fish")
	pan_recovered=true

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
	hold_work(sink,Menu.rules(5).wash_time)
	if state.phase!="open" and state.stock==before:
		check(state.stations[sink].item=="dirty","real wash interrupted by closing")
		closing_washes+=1;return
	check(state.stock==before+1 and state.stations[sink].item=="","actual wash restored stock")
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://sushi-course5-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"11":{"chapter":9,"days":4,"served":20}}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":5})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor");use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual decoration")
	for day in range(1,4):
		if day>1:game.command("advance")
		check(state.phase=="prep" and state.day==day and state.stock==4,"actual prep and stock")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,6][day-1] and Rules.Day.interval(state)==[30.0,26.0,22.0][day-1] and Rules.Day.patience(state)==[165.0,165.0,155.0][day-1],"unchanged schedule and patience")
		var today:=0
		if day==2:
			var t1:=customer();use(t1)
			var t2:=customer();use(t2)
			var orders:Array=state.guests.filter(func(g):return g.state=="wait")
			check(orders.size()==2 and orders.any(func(g):return g.dish==Menu.key(Menu.I.FISH_PLATE)) and orders.any(func(g):return g.dish==Menu.key(Menu.I.FISH_ROLL)),"two actual orders")
			var fish_table:int=orders.filter(func(g):return g.dish==Menu.key(Menu.I.FISH_PLATE))[0].table
			var roll_table:int=orders.filter(func(g):return g.dish==Menu.key(Menu.I.FISH_ROLL))[0].table
			await _swap_sashimi();use(roll_table)
			check(state.hands[0]==Menu.key(Menu.I.FISH_PLATE),"real wrong dish retained")
			wrong_rejected=true
			await _serve(fish_table,"sashimi_target");await _wash()
			await _burn();await _two_plates()
			await _serve(roll_table,"roll_target");await _wash()
			today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			var roll:bool=guest.dish==Menu.key(Menu.I.FISH_ROLL)
			var spare:bool=state.stations[station("counter",1)].item=="plate"
			await _normal(roll,spare,day==3);await _serve(table);await _wash();today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary") and today==state.total and state.missed==0,"actual day complete")
		game.screen();await process_frame
		if day<3:check(not Store.new(path).profile.lesson_records.has("4"),"partial day not completion")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("4")=={"chapter":5,"days":3,"served":15},"actual final stable stop4 persisted")
	for k in records:check(reloaded.profile.lesson_records.get(k)==records[k],"prior stable record unchanged "+k)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=5;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 15/15")),"actual reloaded course record")
	await capture(output_dir,"completed")
	check(state.served==15 and served_count==15 and washed>=14 and washed+closing_washes==15 and sashimi>0 and sushi>0 and merged and reused and pan_recovered and wrong_rejected and moved,"complete real fifteen dishes, cookware and plate handling")
	print("SUSHI PLATE SWAP TOUCH ",checks," checks ",errors," failures sashimi=",sashimi," sushi=",sushi," washes=",washed," closing=",closing_washes," baseline=",baseline)
	game.queue_free();await process_frame;await create_timer(.25).timeout;await process_frame;quit(int(errors>0))
