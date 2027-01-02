extends "res://tests/restaurant/sushi_touch_service.gd"
## Actual raw rice pot pickup, paused counter storage, and return during
## the normal three-day course. All actions use the existing touch path.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Sushi:=Tutorial.SushiLesson
var baseline:=false
var burnt_baseline:=false
var burnt_served:=false
var moved:=false
var closing_washes:=0

func _pot_advice(id:int,token:String,name:String):
	if not baseline:
		await present(id,token,name)
		return
	var missing:=Sushi.step(state)
	game.room.draw(state,0);game.ui.update(state,game.contexts())
	check(missing.is_empty(),"old missing pot recovery target")
	check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"old pooled target absent")
	print("SUSHI ACTUAL POT RECOVERY baseline target=",missing," hint=",game.ui.gameplay.get_node("Layout/LessonCoach/Text").text)
	await capture(output_dir,name)

func _normal(roll:bool,spare:bool=false,reverse:bool=false):
	if not roll or moved:
		await super._normal(roll,spare,reverse)
		return
	var stove:=station("stove")
	var pass_id:=station("counter")
	_rice()
	_tick(3.0)
	var progress:float=state.stations[stove].time
	check(progress>=2.9 and progress<Menu.rules(5).boil_time,"actual partial boil heat")
	use(stove)
	check(state.hands[0]==Menu.key(Menu.I.POT_RAW) and state.stations[stove].item=="" and is_equal_approx(state.hand_heat[0],progress),"real empty-hand removal preserves raw pot and heat")
	var valid:=Rules.Cooking.simulate(state,state.stations[stove],state.hands[0],state.hand_heat[0])
	check(valid.get("hand","?")=="" and valid.get("item","")==Menu.key(Menu.I.POT_RAW) and is_equal_approx(float(valid.get("time",-1)),progress),"actual legal return plan preserves heat")
	await _pot_advice(stove,"放回煮饭台","held_before" if baseline else "held_after")
	use(pass_id)
	check(state.hands[0]=="" and state.stations[pass_id].item==Menu.key(Menu.I.POT_RAW) and is_equal_approx(state.stations[pass_id].time,progress),"raw pot legally on pass with prior heat")
	_tick(4.0)
	check(is_equal_approx(state.stations[pass_id].time,progress) and Rules.Cooking.processing(state,state.stations[pass_id])==0.0,"counter does not keep boiling")
	var pickup:=Rules.Cooking.simulate(state,state.stations[pass_id],"")
	check(pickup.get("hand","")==Menu.key(Menu.I.POT_RAW) and is_equal_approx(float(pickup.get("heat",-1)),progress),"actual raw pot retrieval preserves heat")
	print("SUSHI ACTUAL STAGED POT progress=",progress," stored=",state.stations[pass_id].time," legal=",pickup," step=",Sushi.step(state)," stove=",stove," pass=",pass_id)
	await _pot_advice(pass_id,"取回未熟米饭锅","staged_before" if baseline else "staged_after")
	use(pass_id)
	check(state.stations[pass_id].item=="" and is_equal_approx(state.hand_heat[0],progress),"actual take back")
	await _pot_advice(stove,"放回煮饭台","return_before" if baseline else "return_after")
	use(stove)
	check(state.hands[0]=="" and state.stations[stove].item==Menu.key(Menu.I.POT_RAW) and is_equal_approx(state.stations[stove].time,progress),"real stove return resumes prior heat")
	_tick(1.0)
	check(state.stations[stove].time>progress,"shared heat resumed")
	await _fish(spare)
	if reverse:
		_rice_ready();use(stove)
		check(state.hands[0]==Menu.key(Menu.I.FISH_RICE),"actual rice-first partial")
		await present(station("nori"),"将海苔加入鱼肉米饭盘","rice_first_resume")
		use(station("nori"))
	else:
		await present(station("nori"),"先取海苔")
		use(station("nori"));_rice_ready()
		await present(stove,"米饭已熟","resumed_ready")
		use(stove)
	check(state.hands[0]==Menu.key(Menu.I.FISH_ROLL),"actual roll after returning interrupted raw pot")
	moved=true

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
	burnt_baseline="--burnt-baseline" in args
	if not args.is_empty() and not args[0].begins_with("--"):output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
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
			await _normal(false);use(roll_table)
			check(state.hands[0]==Menu.key(Menu.I.FISH_PLATE),"real wrong dish retained")
			wrong_rejected=true
			# Actual completed plate and a burnt (non-spreading) rice pot.
			var pass_id:=station("counter")
			var stove:=station("stove")
			use(pass_id);_rice()
			_tick(Menu.rules(5).boil_time+Menu.rules(5).burn_grace+.1)
			check(state.stations[stove].item==Menu.key(Menu.I.POT_BURNT) and not state.stations[stove].get("fire",false),"actual safe burnt pot")
			check(state.stations[pass_id].item==Menu.key(Menu.I.FISH_PLATE),"actual staged matching sashimi")
			if burnt_baseline:
				var old:=Sushi.step(state)
				check(old.get("target",-1)==stove,"old prompt wrongly prefers burnt pot")
				game.room.draw(state,0);game.ui.update(state,game.contexts())
				await capture(output_dir,"burnt_staged_before")
			else:await present(pass_id,"取交接桌刺身","burnt_staged_after")
			use(pass_id)
			if burnt_baseline:
				var old:=Sushi.step(state)
				check(old.get("target",-1)!=fish_table and old.get("message","").contains("手中物品先放空桌"),"old prompt tells player to stage finished dish")
				game.room.draw(state,0);game.ui.update(state,game.contexts())
				await capture(output_dir,"burnt_held_before")
				use(fish_table);served_count+=1;sashimi+=1
			else:await _serve(fish_table,"burnt_held_after")
			check(state.hands[0]=="" and state.stations[stove].item==Menu.key(Menu.I.POT_BURNT),"served while safe burnt pot unchanged")
			burnt_served=true
			# Once dish served, the original recovery remains available.
			use(stove);use(station("trash"));use(stove)
			check(state.stations[stove].item==Menu.key(Menu.I.POT),"actual burnt pot recovered")
			await _wash()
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
	check(state.served==15 and served_count==15 and washed>=14 and washed+closing_washes==15 and sashimi>0 and sushi>0 and merged and reused and pan_recovered and wrong_rejected and moved and burnt_served,"complete real fifteen dishes, cookware and plate handling")
	print("SUSHI POT RETURN TOUCH ",checks," checks ",errors," failures sashimi=",sashimi," sushi=",sushi," washes=",washed," closing=",closing_washes," baseline=",baseline," burnt_baseline=",burnt_baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
