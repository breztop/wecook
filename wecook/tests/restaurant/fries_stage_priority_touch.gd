extends "res://tests/restaurant/fries_touch_service.gd"
## Actual three-day interaction replay: serve a finished staged dish before
## clearing another already-burnt batch. No invented guest or item state.
const Store:=preload("res://modes/restaurant/game/store.gd")
var baseline:=false
var rack_baseline:=false
var urgent_table:=-1
var handled:=false
var closing_washes:=0

func _stage_and_burn():
	var fryer:=station("fryer")
	var pass_id:=station("counter",1)
	await _normal(false)
	use(pass_id)
	check(state.stations[pass_id].item==Menu.key(Menu.I.FRIES_DISH) and state.hands[0]=="","actual finished fries staged")
	var stock:int=state.stock
	_load(false)
	_tick(Menu.rules(8).cook_time+Menu.rules(8).burn_grace+.1)
	check(Menu.item_id(state.stations[fryer].item) in Menu.State.BURNT and not state.stations[fryer].get("fire",false),"second batch actually burned")
	# Both concurrent day-one orders were accepted through the real guest system at
	# different times. Let the oldest actual countdown reach twelve seconds.
	var guest:Dictionary=state.guests[state.stations[urgent_table].guest]
	_tick(maxf(0.0,guest.left-12.0))
	check(guest.state=="wait" and guest.left>10.0 and guest.left<=12.1 and Fry._deadline_guest(state).table==urgent_table,"actual oldest guest deadline")
	check(Menu.item_id(state.stations[fryer].item) in Menu.State.BURNT and not state.stations[fryer].get("fire",false),"already burned quick oil remains stable, not a fire")
	check(state.stock==stock and state.stations[pass_id].item==Menu.key(Menu.I.FRIES_DISH),"ready dish and inventory unchanged")
	var old:=Fry.step(state)
	print("FRY ACTUAL STAGED VS BURNT waiting=",guest.left," target=",old," stage=",pass_id," fryer=",fryer)
	if baseline:
		await present(fryer,"炸锅已烧焦","priority_before")
	else:
		await present(pass_id,"先取已装盘薯条","priority_after")
	use(pass_id)
	check(state.hands[0]==Menu.key(Menu.I.FRIES_DISH),"actual plated fries collected")
	await _serve(urgent_table,true)
	check(Menu.item_id(state.stations[fryer].item) in Menu.State.BURNT,"serve ready meal before cleanup")
	# The cook has occupied every surface before noticing the stale batch.
	# Three real raw potatoes block all legal plate staging.
	var rack:=station("rack")
	var board:=station("board")
	var pass0:=station("counter")
	for target in [pass0,pass_id,board]:
		use(station("potato"));use(target)
	use(rack)
	check(state.hands[0]=="plate" and Fry._stage(state,"plate")<0 and Fry._place(state,["board"],"plate")<0,"actual full surfaces reject clean plate")
	check(Fry._return_clean_plate(state)==rack,"real rack return available")
	print("FRY FULL BURNT plan=",Fry.step(state)," hint=",Tutorial.hint(state)," rack=",rack," stock=",state.stock)
	if rack_baseline:
		check(Fry.step(state).is_empty(),"old full burnt fryer has no actionable target")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		await capture(output_dir,"full_burnt")
	else:
		await present(rack,"空桌已满，把净盘放回盘架。","full_burnt")
	use(rack)
	check(state.stock==stock and state.hands[0]=="","canonical rack restocks clean plate")
	await present(fryer,"空手取出","cleanup")
	use(fryer)
	await present(station("trash"),"丢进垃圾桶","discard")
	use(station("trash"))
	check(state.stations[fryer].item=="" and state.hands[0]=="" and state.stock==stock,"actual burn removed without losing plate")
	for target in [pass0,pass_id,board]:
		check(state.stations[target].item=="potato","surplus raw potato was not mutated by recovery")
		if target==board:hold_work(board,Menu.rules(8).chop_time)
		use(target);use(station("trash"))
		check(state.stations[target].item=="" and state.hands[0]=="","actual surplus cleanup")
	burned_recovered=true;handled=true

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
	rack_baseline="--rack-baseline" in args
	if not args.is_empty() and not args[0].begins_with("--"):output_dir=args[0]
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
			await _stage_and_burn()
			await _wash()
			for n in range(1,2):
				await _normal(false)
				await _serve(orders[n])
				await _wash()
			today=2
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
	check(state.served==11 and served_count==11 and washed>=10 and washed+closing_washes==11 and burned_recovered and next_batch and ordered_pair and handled,"complete real eleven dishes and clean plates")
	print("FRY STAGED PRIORITY TOUCH ",checks," checks ",errors," failures served=",served_count," washes=",washed," closing washes=",closing_washes," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
