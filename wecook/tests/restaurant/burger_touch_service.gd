extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Full three days through real touch actions at legal adjacent cells.
## Continuous physical walking is covered by the separate LAN meal.
var washed:=0
var served_count:=0
var normal:=0
var deluxe:=0
var wrong_rejected:=false
var pan_recovered:=false
var staged_beef:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _chop(kind:String):
	var board:=station("board")
	use(station(kind));use(board)
	hold_work(board,Menu.rules(0).chop_time)
	use(board)

func _load():
	_chop("raw")
	use(station("grill"))
	check(state.stations[station("grill")].item in [Menu.key(Menu.I.CUT_BEEF),Menu.key(Menu.I.PAN_BEEF)],"actual beef loaded")

func _ready():
	var g:Dictionary=state.stations[station("grill")]
	_tick(maxf(0.0,Menu.rules(0).cook_time-g.time)+.1)
	check(g.item==Menu.key(Menu.I.HOT_BEEF),"real hot beef")

func _recover():
	var grill:=station("grill")
	var counter:=station("counter")
	var rack:=station("rack")
	_load()
	use(rack)
	_tick(Menu.rules(0).cook_time+Menu.rules(0).burn_grace+.1)
	check(state.stations[grill].item==Menu.key(Menu.I.PAN_BURNT),"real burn")
	use(grill)
	check(state.hands[0]=="plate","burnt pan rejected with clean plate")
	await present(counter,"手中物品先放空桌","burn_plate")
	use(counter)
	await present(grill,"空手取出焦锅","burn_pan")
	use(grill)
	await present(station("trash"),"保留空锅","clean_pan")
	use(station("trash"))
	check(state.hands[0]==Menu.key(Menu.I.SKILLET),"real empty skillet retained")
	await present(grill,"放回煎锅台","return_pan")
	use(grill)
	check(state.stations[grill].item==Menu.key(Menu.I.SKILLET),"real skillet reinstalled")
	pan_recovered=true

func _make_base(is_deluxe:bool,show:bool=false,buffered_plate:bool=false):
	var grill:=station("grill")
	var counter:=station("counter")
	var assembly:=station("counter",1)
	var rack:=station("rack")
	_load()
	if is_deluxe:
		_chop("cheese")
		use(counter)
		check(state.stations[counter].item==Menu.key(Menu.I.CUT_CHEESE),"cheese prepared during heat")
	if buffered_plate:
		use(counter)
	else:use(rack)
	_ready()
	await present(grill,"牛肉已熟")
	use(grill)
	check(state.hands[0]==Menu.key(Menu.I.BEEF_DISH),"actual partial beef plate")
	if show:
		use(assembly)
		await present(assembly,"取交接桌的牛肉盘","staged_beef")
		use(assembly)
		staged_beef=true
	await present(station("bun"),"还缺面包","bun" if show else "")
	use(station("bun"))
	check(state.hands[0]=="burger","canonical base burger")

func _finish_cheese():
	await present(station("counter"),"芝士与汉堡组合","cheese")
	use(station("counter"))
	check(state.hands[0]=="deluxe","actual deluxe")

func _serve(table:int,show:=""):
	var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
	check(state.hands[0]==guest.dish,"matches actual guest order")
	await present(table,"送到已点餐",show)
	if guest.dish=="burger":normal+=1
	else:deluxe+=1
	use(table)
	check(state.hands[0]=="","actual order served")
	served_count+=1

func _wash():
	var table:=dirty_table()
	if table<0:return
	use(table)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	# Other waiting orders can legitimately take priority over cleaning;
	# after the last guest or low stock the shared guide directs work.
	if state.guests.all(func(g):return g.state!="wait") or state.stock<=1:
		await present(sink,"长按交互键清洗","wash" if washed==0 else "")
	var before:int=state.stock
	hold_work(sink,Menu.rules(0).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","actual clean plate restored")
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":4})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration")
	for day in range(1,4):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual daily preparation")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,4,5][day-1] and Rules.Day.interval(state)==[30.0,27.0,27.0][day-1],"unchanged day schedule")
		if day==1:await capture(output_dir,"opening")
		var today:=0
		if day==2:
			var t1:=customer();use(t1)
			var t2:=customer();use(t2)
			var orders:Array=state.guests.filter(func(g):return g.state=="wait")
			check(orders.size()==2 and orders.any(func(g):return g.dish=="burger") and orders.any(func(g):return g.dish=="deluxe"),"two actual distinct orders")
			var classic:int=orders.filter(func(g):return g.dish=="burger")[0].table
			var cheese:int=orders.filter(func(g):return g.dish=="deluxe")[0].table
			await _make_base(false,true)
			use(cheese)
			check(state.hands[0]=="burger","wrong burger not consumed by cheese order")
			wrong_rejected=true
			# A finished meal staged on the pass can be collected with the
			# clean plate already in hand; the canonical exchange keeps it.
			var pass_id:=station("counter",1)
			use(pass_id);use(station("rack"))
			check(state.hands[0]=="plate" and state.stations[pass_id].item=="burger","actual staged classic and carried clean plate")
			await present(pass_id,"用净盘交换汉堡","plate_swap")
			use(pass_id)
			check(state.hands[0]=="burger" and state.stations[pass_id].item=="plate","legal exchange retains clean plate")
			await _serve(classic,"classic_target")
			use(pass_id);use(station("rack"))
			check(state.hands[0]=="" and state.stations[pass_id].item=="","clean plate returned to rack without loss")
			await _make_base(true)
			await _finish_cheese()
			await _serve(cheese,"deluxe_target")
			await _wash();await _wash();today=2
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
			await _serve(table)
			await _wash()
			today+=1
		for i in 1600:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"actual day fully served")
		if errors:break
	check(state.served==13 and served_count==13 and washed==13 and normal>0 and deluxe>0 and wrong_rejected and pan_recovered and staged_beef,"full thirteen real orders and washes")
	print("BURGER TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," classic=",normal," deluxe=",deluxe)
	game.queue_free();await process_frame;quit(int(errors>0))
