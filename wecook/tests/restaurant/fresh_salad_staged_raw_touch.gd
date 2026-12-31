extends "res://tests/restaurant/fresh_salad_return_touch.gd"
## Full real lesson two, including prior mixed order and stacked plate cases.
## New ambiguity: the second pass already contains the lettuce we need.
var staged_recovered:=false
var staged_baseline:=false

func _make_tomato(reverse:bool,table:int,shown:bool):
	if not reverse or staged_recovered:
		await super._make_tomato(reverse,table,shown)
		return
	var rack:=station("rack")
	var board:=station("board")
	var counter:=station("counter")
	var raw_pass:=station("counter",1)
	var raw:=Menu.key(Menu.I.LETTUCE)
	var half:=Menu.key(Menu.I.TOMATO_DISH)
	var cut:=Menu.key(Menu.I.CUT_LETTUCE)
	_chop("redfruit");use(board)
	check(state.hands[0]==Menu.key(Menu.I.CUT_TOMATO),"actual cut tomato")
	await present(rack,"番茄可先装净盘","tomato_first")
	use(rack)
	check(state.hands[0]==half,"actual partial tomato plate")
	use(table);check(state.hands[0]==half and state.guests[state.stations[table].guest].state=="wait","actual partial plate rejected")
	await present(counter,"还不是完整沙拉","half_plate")
	use(counter)
	await present(station("lettuce"),"还缺生菜","lettuce")
	use(station("lettuce"));use(raw_pass)
	check(state.stations[counter].item==half and state.stations[raw_pass].item==raw,"actual partial tomato plate and staged raw lettuce")
	check(state.hands[0]=="" and state.stations[board].item=="","hands free and board genuinely empty")
	var take:=Rules.Cooking.simulate(state,state.stations[raw_pass],"")
	var put:=Rules.Cooking.simulate(state,state.stations[board],raw)
	check(take.get("hand","")==raw and not put.is_empty() and put.hand=="" and put.item==raw,"canonical actual staged take and legal board load")
	check(aim_cell(state.stations[raw_pass].cell,raw_pass),"same actual camera and pose")
	var decision:=Tutorial.service_step(state)
	print("FRESH ACTUAL STAGED RAW pass=",raw_pass," board=",board," plate=",counter," stock=",state.stock," plan=",decision," hint=",Tutorial.hint(state)," legal=",take," then=",put)
	if staged_baseline:
		check(decision.is_empty(),"old guide omitted actual raw pass")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"actual marker absent")
		await capture(output_dir,"staged_before")
	else:
		await present(raw_pass,"取交接桌生菜","staged_after")
	use(raw_pass)
	check(state.hands[0]==raw and state.stations[raw_pass].item=="","reused exact existing ingredient")
	use(board)
	await present(board,"空手长按交互键","staged_board")
	hold_work(board,Menu.rules(2).chop_time);use(board)
	check(state.hands[0]==cut,"actual reused lettuce now cut")
	await present(counter,"番茄盘与切好的生菜组合","staged_combine")
	use(counter)
	if state.hands[0]=="":use(counter)
	check(state.hands[0]==Menu.key(Menu.I.TOMATO_SALAD_DISH),"actual complete tomato salad with no additional raw")
	staged_recovered=true;reverse_tested=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	staged_baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://fresh-course2-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	# Persistence fixtures for already completed neighbouring lessons and career
	# data; only the new lesson2 record is earned by the live run below.
	var old:={"0":{"chapter":1,"days":3,"served":6},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"9":{"chapter":7,"days":4,"served":22},"10":{"chapter":8,"days":4,"served":18},"11":{"chapter":9,"days":4,"served":20},"12":{"chapter":10,"days":4,"served":21}}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":old}),"existing profile fixture")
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
	for k in old:check(reloaded.profile.lesson_records.get(k)==old[k],"prior record unchanged "+k)
	check(reloaded.profile.wins==2 and reloaded.profile.best==6 and reloaded.profile.timed_records.get("10/1/2")==85,"prior neighbouring courses and career untouched")
	game.ui.store=reloaded;game.ui.tutorial_chapter=2;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 10/10")),"reopened course actual stored completion")
	await capture(output_dir,"completed")
	check(state.served==10 and basic+tomato==10 and basic>0 and tomato>0 and reverse_tested and mixed_tested and batch_done and staged_recovered and dirty_cycles==10,"all ten actual salads and washes with stacked pass recovery")
	print("FRESH STAGED RAW TOUCH ",checks," checks ",errors," failures; lettuce=",basic," tomato=",tomato," washes=",dirty_cycles," baseline=",staged_baseline)
	game.queue_free()
	await process_frame
	# Normal scene destruction before terminating OS process; allow the
	# audio mixer to retire the playback, without stream manipulation.
	await create_timer(.25).timeout
	await process_frame
	quit(int(errors>0))
