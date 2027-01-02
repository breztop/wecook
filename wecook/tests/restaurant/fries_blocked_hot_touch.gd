extends "res://tests/restaurant/fries_touch_service.gd"
## Actual three-day interaction replay: return the next cut potato to an
## available board when both passes are full and the previous batch is hot.
## No invented guest or item state.
const Store:=preload("res://modes/restaurant/game/store.gd")
var baseline:=false
var urgent_table:=-1
var handled:=false
var closing_washes:=0

func _blocked_hot():
	var fryer:=station("fryer")
	var board:=station("board")
	var pass0:=station("counter")
	var pass1:=station("counter",1)
	var rack:=station("rack")
	var cut:=Menu.key(Menu.I.CUT_POTATO)
	_load(false)
	use(rack);use(pass0);use(rack);use(pass1)
	_chop()
	_wait_hot()
	check(state.hands[0]==cut and state.stations[board].item=="" and state.stations[pass0].item=="plate" and state.stations[pass1].item=="plate","actual full passes and prepared spare potato")
	check(Rules.Cooking.simulate(state,state.stations[pass0],cut).is_empty() and Rules.Cooking.simulate(state,state.stations[pass1],cut).is_empty(),"actual full passes reject spare potato")
	var put:=Rules.Cooking.simulate(state,state.stations[board],cut)
	check(put.get("hand","?")=="" and put.get("item","")==cut,"canonical empty board accepts spare cut potato")
	var old:=Fry.step(state)
	print("FRY ACTUAL BLOCKED HOT hand=",state.hands[0]," plate0=",pass0," plate1=",pass1," board=",board," time=",Fry.remaining(state,state.stations[fryer])," plan=",old," hint=",Tutorial.hint(state))
	if baseline:
		check(old.is_empty(),"old guide has no legal target")
		check(Tutorial.hint(state).contains("空桌"),"old generic guide requires full counter")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"old marker absent")
		await capture(output_dir,"blocked_before")
	else:
		await present(board,"土豆先放砧板","blocked_after")
		check(Fry.step(state).args[0]>0,"remaining fry window retained")
	use(board)
	await present(pass0,"取空桌净盘","take_plate")
	use(pass0);await present(fryer,"拿盘装盘","plate_hot");use(fryer)
	await _serve(urgent_table,true)
	check(state.stations[board].item==cut and state.stations[pass1].item=="plate","spare potato and second plate preserved")
	await _wash()
	use(board);use(fryer);use(pass1);_wait_hot();await present(fryer,"拿盘装盘","reuse_spare");use(fryer)
	var second:int=Fry._deadline_guest(state).table
	await _serve(second);await _wash()
	# The original two tables cannot seat all three day-one guests at once.
	var third:=customer()
	if third<0:return
	use(third)
	await _normal(false)
	await _serve(third);await _wash()
	handled=true

func _wash():
	var table:=dirty_table()
	if table<0:return
	use(table)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	if Fry.step(state).get("target",-2)==sink:
		await present(sink,"长按交互键清洗","sink" if washed==0 else "")
	var stock:int=state.stock
	hold_work(sink,Menu.rules(8).wash_time)
	# A final guest may leave sooner than the full wash animation.
	# The ordinary next-day reset restores the inventory, never count
	# an interrupted wash as completed.
	if state.phase!="open" and state.stock==stock:
		check(state.stations[sink].item=="dirty","closing interrupted a real loaded sink")
		closing_washes+=1
		return
	check(state.stock==stock+1 and state.stations[sink].item=="","actual clean plate restored")
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://fry-course3-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	var old_records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"11":{"chapter":9,"days":4,"served":20}}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":old_records}),"prior course and career fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":3})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor");use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decor placement")
	for day in range(1,4):
		if day>1:game.command("advance")
		check(state.phase=="prep" and state.day==day and state.stock==4,"actual daily prep and clean inventory")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"real open button")
		start.pressed.emit();await process_frame
		check(state.total==[3,4,4][day-1] and Rules.Day.interval(state)==[35.0,29.0,21.0][day-1] and Rules.Day.patience(state)==[160.0,155.0,145.0][day-1],"original guest schedule and patience")
		var today:=0
		if day==1:
			var orders:Array[int]=[]
			for n in 2:
				var table:=customer()
				if table<0:quit(1);return
				use(table);orders.append(table)
			urgent_table=orders[0]
			await _blocked_hot()
			today=3
		if day==3:
			var one:=customer()
			if one<0:quit(1);return
			use(one)
			var two:=customer()
			if two<0:quit(1);return
			use(two)
			var first:int=Fry._deadline_guest(state).table
			await _normal(false);await _serve(first,true)
			await _normal(false);await _serve(two if first==one else one)
			await _wash();await _wash()
			today=2;ordered_pair=true
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var buffered:bool=state.stations[station("counter")].item==Menu.key(Menu.I.CUT_POTATO)
			await _normal(buffered,day==2 and today==0)
			await _serve(table);await _wash();today+=1
		for i in 1200:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary") and today==state.total and state.missed==0,"real daily completion")
		game.screen();await process_frame
		if day<3:check(not Store.new(path).profile.lesson_records.has("2"),"no partial completion save")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("2")=={"chapter":3,"days":3,"served":11},"actual final stop2 stored")
	for key in old_records:check(reloaded.profile.lesson_records.get(key)==old_records[key],"preserved prior stable "+key)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=3;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 11/11")),"actual reopened lesson record")
	await capture(output_dir,"completed")
	check(state.served==11 and served_count==11 and washed>=10 and washed+closing_washes==11 and next_batch and ordered_pair and handled,"complete real eleven dishes and clean plates")
	print("FRY BLOCKED HOT TOUCH ",checks," checks ",errors," failures served=",served_count," washes=",washed," closing washes=",closing_washes," baseline=",baseline)
	game.queue_free();await process_frame;await create_timer(.25).timeout;await process_frame;quit(int(errors>0))
