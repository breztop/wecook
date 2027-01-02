extends "res://tests/restaurant/burger_touch_service.gd"
## Actual current-order cheese assembly vs an additional staged beef plate,
## including full three-day touch replay. No invented guest/item state.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Burger:=Tutorial.BurgerLesson
var baseline:=false
var assembly_checked:=false
var burnt_baseline:=false
var burnt_service_checked:=false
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

func _mixed_staged():
	var first:=customer()
	if first<0:return
	use(first)
	var guest:Dictionary=state.guests[state.stations[first].guest]
	check(guest.dish=="deluxe","actual first deluxe on day two")
	var board:=station("board")
	var base_pass:=station("counter")
	var beef_pass:=station("counter",1)
	var grill:=station("grill")
	await _make_base(false,true)
	use(base_pass)
	# Prepare a genuinely cooked spare beef plate before chopping cheese.
	_load();use(station("rack"));_ready();use(grill)
	check(state.hands[0]==Menu.key(Menu.I.BEEF_DISH),"actual spare beef plate")
	use(beef_pass)
	_chop("cheese");use(board)
	check(state.stations[base_pass].item=="burger" and state.stations[beef_pass].item==Menu.key(Menu.I.BEEF_DISH) and state.stations[board].item==Menu.key(Menu.I.CUT_CHEESE) and state.hands[0]=="","actual ready-to-combine pair and spare beef plate")
	var take:=Rules.Cooking.simulate(state,state.stations[base_pass],"")
	var merge:=Rules.Cooking.simulate(state,state.stations[board],take.get("hand",""))
	check(take.get("hand","")=="burger" and (merge.get("hand","")=="deluxe" or merge.get("item","")=="deluxe"),"actual canonical immediate deluxe assembly")
	var plan:=Burger.step(state)
	print("BURGER ACTUAL ASSEMBLY PRIORITY first_left=",guest.left," base=",base_pass," cheese=",board," spare_beef=",beef_pass," plan=",plan)
	if baseline:
		await present(beef_pass,"取交接桌的牛肉盘","assembly_before")
	else:
		await present(base_pass,"取交接桌配料，组合芝士汉堡","assembly_after")
	use(base_pass)
	await present(board,"芝士与汉堡组合","assemble")
	use(board)
	if state.hands[0]=="":use(board)
	check(state.hands[0]=="deluxe" and state.stations[beef_pass].item==Menu.key(Menu.I.BEEF_DISH),"actual matched dish and spare beef retained")
	var second:=customer()
	if second<0:return
	use(second)
	var other:Dictionary=state.guests[state.stations[second].guest]
	check(other.dish=="burger","actual second classic")
	use(second)
	check(state.hands[0]=="deluxe" and other.state=="wait","wrong completed dish rejected");wrong_rejected=true
	await _serve(first,"deluxe_served")
	await present(beef_pass,"取交接桌的牛肉盘","spare_beef_reused")
	use(beef_pass);await present(station("bun"),"还缺面包","spare_bun");use(station("bun"))
	await _serve(second,"classic_served")
	await _wash();await _wash()
	for n in 2:
		var table:=customer()
		if table<0:return
		use(table)
		var g:Dictionary=state.guests[state.stations[table].guest]
		var wants:bool=g.dish=="deluxe"
		await _make_base(wants)
		if wants:await _finish_cheese()
		await _serve(table);await _wash()
	assembly_checked=true

# A cooked and plated order is safe; an already burnt training skillet
# cannot progress to fire. Serve the real waiting guest before cleaning.
func _burnt_service(table:int):
	var grill:=station("grill")
	var counter:=station("counter")
	var bin:=station("trash")
	use(counter)
	check(state.stations[counter].item=="burger","real finished classic staged")
	_load()
	_tick(Menu.rules(0).cook_time+Menu.rules(0).burn_grace+.1)
	check(state.stations[grill].item==Menu.key(Menu.I.PAN_BURNT) and state.hands[0]=="","real burnt skillet alongside finished order")
	var plan:=Burger.step(state)
	print("BURGER BURNT SERVICE target=",plan," pass=",counter," grill=",grill)
	if burnt_baseline:
		await present(grill,"空手取出焦锅","burnt_service_before")
	else:
		await present(counter,"取交接桌的原味汉堡","burnt_service_after")
	use(counter)
	check(state.hands[0]=="burger","real staged dish retrieved")
	if burnt_baseline:
		await present(station("counter"),"手中物品先放空桌","burnt_held_before")
	else:
		await present(table,"送到已点餐","burnt_held_after")
	use(table)
	check(state.hands[0]=="" and state.stations[table].item=="burger" and state.guests[state.stations[table].guest].state=="eat" and state.stations[grill].item==Menu.key(Menu.I.PAN_BURNT),"actual dish served before cleanup")
	normal+=1;served_count+=1
	await present(grill,"空手取出焦锅","burnt_cleanup")
	use(grill);await present(bin,"保留空锅");use(bin)
	await present(grill,"放回煎锅台");use(grill)
	check(state.stations[grill].item==Menu.key(Menu.I.SKILLET),"actual empty skillet restored")
	burnt_service_checked=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	burnt_baseline="--burnt-baseline" in args
	if not args.is_empty() and not args[0].begins_with("--"):output_dir=args[0]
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
			if recover:await _burnt_service(table)
			else:await _serve(table)
			await _wash();today+=1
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
	check(state.served==13 and served_count==13 and washed>=12 and washed+closing_washes==13 and normal>0 and deluxe>0 and wrong_rejected and pan_recovered and staged_beef and assembly_checked and burnt_service_checked,"all thirteen real dishes and plate handling")
	print("BURGER ASSEMBLY PRIORITY TOUCH ",checks," checks ",errors," failures classic=",normal," deluxe=",deluxe," washes=",washed," closing=",closing_washes," baseline=",baseline)
	game.queue_free();await process_frame;await create_timer(.25).timeout;await process_frame;quit(int(errors>0))
