extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Three real days via touch buttons/actual hand rules at verified adjacent
## poses (continuous physical traversal is covered separately in LAN).
var basic:=0
var tomato:=0
var dirty_cycles:=0
var mixed_tested:=false
var reverse_tested:=false
const Salad:=Tutorial.FreshSalad

func _generic():
	game.room.draw(state,0)
	game.ui.update(state,game.contexts())
	check(Tutorial.service_step(state).is_empty(),"no repeated first-lesson guide for ordinary step")
	check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"no ambiguity marker during basic prep")
	await process_frame

func _order(table:int):
	use(table)
	check(state.guests[state.stations[table].guest].state=="wait","actual order taken")

func _chop(source:String):
	var board:=station("board")
	use(station(source));use(board)
	hold_work(board,Menu.rules(2).chop_time)

func _make_base():
	_chop("lettuce")
	use(station("rack"));use(station("board"))
	check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH),"real lettuce salad")

func _make_tomato(reverse:bool,table:int,shown:bool):
	var rack:=station("rack")
	var counter:=station("counter")
	var board:=station("board")
	if reverse:
		_chop("redfruit");use(board)
		check(state.hands[0]==Menu.key(Menu.I.CUT_TOMATO),"chopped tomato")
		await present(rack,"番茄可先装净盘","tomato_first" if shown else "")
		use(rack)
		check(state.hands[0]==Menu.key(Menu.I.TOMATO_DISH),"actual tomato-only plate, not completed order")
		use(table)
		check(state.hands[0]==Menu.key(Menu.I.TOMATO_DISH) and state.guests[state.stations[table].guest].state=="wait","half dish genuinely rejected without loss")
		await present(counter,"还不是完整沙拉","half_plate" if shown else "")
		use(counter)
		await present(station("lettuce"),"还缺生菜","lettuce" if shown else "")
		_chop("lettuce");use(board)
		await present(counter,"番茄盘与切好的生菜组合","reverse_combine" if shown else "")
		use(counter)
		if state.hands[0]=="":use(counter)
		reverse_tested=true
	else:
		_make_base()
		use(counter);_chop("redfruit");use(board)
		await present(counter,"切好的番茄与生菜沙拉组合")
		use(counter)
		if state.hands[0]=="":use(counter)
	check(state.hands[0]==Menu.key(Menu.I.TOMATO_SALAD_DISH),"actual complete tomato salad in either preparation order")

func _wash():
	# At most one dirty return from the just-served guest. The test keeps
	# using the actual sink, including its new two-cell footprint.
	var table:=dirty_table()
	if table<0:return
	use(table);check(state.hands[0]=="dirty","real dirty plate taken")
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	check(state.stations[sink].item=="dirty","real two-cell sink holding dirty")
	# Exact shared wash-state guidance, not another request to collect
	# the plate that is already in the sink.
	await present(sink,"长按交互键清洗","sink" if dirty_cycles==0 else "")
	var before:int=state.stock
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","real clean plate restored")
	dirty_cycles+=1

func _serve(table:int,shown:bool=false):
	var actual:String=state.guests[state.stations[table].guest].dish
	if state.day>=2:
		await present(table,"番茄沙拉完成" if actual==Menu.key(Menu.I.TOMATO_SALAD_DISH) else "生菜沙拉完成","matched_table" if shown else "")
	else:
		await _generic()
	use(table)
	check(state.hands[0]=="","matched actual waiting order served")
	if actual==Menu.key(Menu.I.TOMATO_SALAD_DISH):tomato+=1
	else:basic+=1

func _meal(table:int):
	_order(table)
	var dish:String=state.guests[state.stations[table].guest].dish
	if dish==Menu.key(Menu.I.TOMATO_SALAD_DISH):
		var first_reverse:=not reverse_tested
		await _make_tomato(first_reverse,table,first_reverse)
	else:_make_base()
	await _serve(table)
	await _wash()

func _mixed_orders()->int:
	var first:=customer()
	if first<0:return 0
	_order(first)
	var second:=customer()
	if second<0:return 0
	_order(second)
	var first_dish:String=state.guests[state.stations[first].guest].dish
	var second_dish:String=state.guests[state.stations[second].guest].dish
	check(first_dish!=second_dish,"two distinct actual waiting orders")
	if first_dish==second_dish:return 0
	var tomato_table:=first if first_dish==Menu.key(Menu.I.TOMATO_SALAD_DISH) else second
	var basic_table:=second if tomato_table==first else first
	await _make_tomato(false,tomato_table,false)
	await present(tomato_table,"番茄沙拉完成","mixed_ready")
	# Touch the WRONG table deliberately. The real order kernel rejects
	# it; the matching table and the held finished plate must not change.
	var count_before:int=state.served
	use(basic_table)
	check(state.hands[0]==Menu.key(Menu.I.TOMATO_SALAD_DISH) and state.served==count_before and state.guests[state.stations[basic_table].guest].state=="wait","actual wrong-table attempt rejected")
	await present(tomato_table,"番茄沙拉完成","wrong_table")
	# Both cooks can legally exchange a finished salad for a clean plate.
	var counter:=station("counter")
	var rack:=station("rack")
	use(counter);use(rack)
	check(state.hands[0]=="plate" and state.stations[counter].item==Menu.key(Menu.I.TOMATO_SALAD_DISH),"real staged tomato salad and held clean plate")
	var exchange:=Rules.Cooking.simulate(state,state.stations[counter],"plate")
	check(exchange.get("hand","")==Menu.key(Menu.I.TOMATO_SALAD_DISH) and exchange.get("item","")=="plate","actual canonical swap")
	await present(counter,"交换沙拉","swap")
	use(counter)
	check(state.hands[0]==Menu.key(Menu.I.TOMATO_SALAD_DISH) and state.stations[counter].item=="plate","real swapped salad and reusable plate")
	await _serve(tomato_table,true)
	use(counter);use(rack)
	_make_base()
	await present(basic_table,"生菜沙拉完成","mixed_basic")
	await _serve(basic_table)
	await _wash();await _wash()
	mixed_tested=true
	return 2

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":2})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	# Actual legal alternate decoration tile near the existing flower.
	var origin:Vector2i=state.stations[decor].cell
	var target:Vector2i
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=origin+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):
			target=candidate;break
	tap(game.controls.touch)
	check(state.tutorial_placed and state.stations[decor].cell!=origin,"actual decoration placement")
	for day in range(1,4):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual daily preparation")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit()
		await process_frame
		check(state.total==[3,3,4][day-1] and Rules.Day.interval(state)==[35.0,31.0,24.0][day-1],"unchanged guests and interval")
		check(Map.blocks(state.stations[station("sink")]).size()==2,"real two-cell sink")
		if day==1:await capture(output_dir,"prep_open")
		# First course of day 3 holds two actual differently ordered guests.
		var served_today:int=0
		if day==3:served_today=await _mixed_orders()
		while served_today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			await _meal(table)
			served_today+=1
		for i in 1200:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary"),"actual course daily end")
		check(served_today==state.total and state.missed==0,"all daily customers served")
		if errors:break
	check(state.served==10 and basic+tomato==10 and basic>0 and tomato>0 and reverse_tested and mixed_tested,"all 10 real touch customers and distinct order scenarios")
	print("FRESH TOUCH ",checks," checks ",errors," failures; lettuce=",basic," tomato=",tomato," real washes=",dirty_cycles)
	game.queue_free();await process_frame;quit(int(errors>0))
