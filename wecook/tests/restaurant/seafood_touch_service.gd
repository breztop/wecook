extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Actual four-day touch controls and real shared seafood cooking. Legal
## adjacent poses isolate targeting; continuous walking separately LAN.
var washed:=0
var served_count:=0
var crab_count:=0
var lobster_count:=0
var rinsed:=0
var chopped:=0
var stage_plate_used:=false
var burned:=false
var wrong_sink:=false
var wrong_table:=false
var parallel:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _prep(crab:bool,show:bool=false,expect_source:bool=true):
	var dirty:=station("dirty_crab" if crab else "dirty_lobster")
	var rinse:=station("rinse")
	var dirty_item:=Menu.key(Menu.I.DIRTY_CRAB if crab else Menu.I.DIRTY_LOBSTER)
	var clean_item:=Menu.key(Menu.I.CRAB if crab else Menu.I.LOBSTER_RAW)
	if expect_source:await present(dirty,"取待洗","source" if show else "")
	use(dirty)
	check(state.hands[0]==dirty_item,"actual dirty seafood caught")
	if not wrong_sink:
		use(station("sink"))
		check(state.hands[0]==dirty_item,"plate sink rejects dirty seafood")
		wrong_sink=true
	await present(rinse,"不能放洗盘水槽","rinse_select" if show else "")
	use(rinse)
	await present(rinse,"长按交互键清洗海鲜","rinse_work" if show else "")
	hold_work(rinse,Menu.State.FoodRules.RINSE_TIME)
	check(state.stations[rinse].item==clean_item,"actual seafood rinsed")
	await present(rinse,"取走","rinse_ready" if show else "")
	use(rinse);rinsed+=1
	if crab:
		var board:=station("board")
		await present(board,"放砧板切配","crab_cut" if show else "")
		use(board)
		await present(board,"长按交互键切螃蟹")
		hold_work(board,Menu.rules(4).chop_time)
		use(board);chopped+=1
		check(state.hands[0]==Menu.key(Menu.I.CUT_CRAB),"actual cut crab")
	else:check(state.hands[0]==Menu.key(Menu.I.LOBSTER_RAW),"actual whole clean lobster")

func _ready(side:int):
	var oven:Dictionary=state.stations[station("steam",side)]
	_tick(maxf(0.0,Menu.rules(4).steam_time-oven.time)+.1)
	check(Menu.item_id(oven.item) in [Menu.I.HOT_STEAMED_CRAB,Menu.I.HOT_STEAMED_LOBSTER],"actual steamed seafood")

func _plate(side:int):
	var staged:=-1
	for n in 2:
		var id:=station("counter",n)
		if state.stations[id].item=="plate":staged=id;break
	if staged>=0:
		await present(staged,"取交接桌净盘","staged_plate")
		var before:int=state.stock
		use(staged)
		check(state.stock==before,"staged plate does not spend rack stock")
		stage_plate_used=true
	else:use(station("rack"))
	await present(station("steam",side),"用净盘取出")
	use(station("steam",side))

func _serve(g:Dictionary,show:=""):
	check(state.hands[0]==g.dish,"actual matching seafood")
	await present(g.table,"送到标记餐桌",show)
	if g.dish==Menu.key(Menu.I.STEAMED_CRAB_DISH):crab_count+=1
	else:lobster_count+=1
	use(g.table);check(state.hands[0]=="","actual service")
	served_count+=1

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
	hold_work(sink,Menu.rules(4).wash_time)
	if state.phase!="open" and state.stock==before:return
	check(state.stock==before+1 and state.stations[sink].item=="","actual wash returned plate")
	washed+=1

func _burn():
	await _prep(true,true)
	var steam:=station("steam")
	var first:=station("counter")
	use(steam);use(station("rack"))
	_tick(Menu.rules(4).steam_time+Menu.rules(4).burn_grace+.1)
	check(state.stations[steam].item==Menu.key(Menu.I.BURNT),"actual burned crab")
	use(steam);check(state.hands[0]=="plate","burnt seafood rejects clean plate")
	await present(first,"手中物品先放空桌","burn_plate")
	use(first)
	await present(steam,"空手取走丢弃","burnt")
	use(steam)
	await present(station("trash"),"丢进垃圾桶","trash")
	use(station("trash"))
	check(state.stations[first].item=="plate" and state.stations[steam].item=="" and state.hands[0]=="","burn cleared and plate preserved")
	burned=true

func _normal(g:Dictionary,side:int):
	var crab:bool=g.dish==Menu.key(Menu.I.STEAMED_CRAB_DISH)
	await _prep(crab,not crab)
	use(station("steam",side))
	_ready(side)
	await _plate(side)
	await _serve(g,"crab_target" if crab else "lobster_target")
	await _wash()

func _pair(first:Dictionary,second:Dictionary):
	var pass0:=station("counter")
	var pass1:=station("counter",1)
	var steam0:=station("steam")
	var steam1:=station("steam",1)
	await _prep(first.dish==Menu.key(Menu.I.STEAMED_CRAB_DISH))
	use(pass0)
	await _prep(second.dish==Menu.key(Menu.I.STEAMED_CRAB_DISH),false,false)
	use(steam1);_tick(3.0)
	use(pass0);use(steam0)
	check(Rules.Cooking.processing(state,state.stations[steam0])>0.0 and Rules.Cooking.processing(state,state.stations[steam1])>0.0,"both real steamers cooking")
	use(station("rack"));use(pass1)
	_ready(0)
	await present(pass1,"取交接桌净盘","two_steamers")
	use(pass1)
	var window:=Tutorial.SeafoodLesson._window(state,state.stations[steam1])
	_tick(maxf(0.0,window-3.9))
	await present(steam1,"用净盘取出","urgent_steamer")
	check(Tutorial.service_step(state).get("urgent",false),"actual urgent shared marker")
	use(steam1)
	if first.dish!=second.dish:
		use(first.table);check(state.hands[0]==second.dish,"wrong dish rejected")
		wrong_table=true
	await _serve(second,"pair_first")
	use(station("rack"));await present(steam0,"用净盘取出","second_steamer")
	use(steam0);await _serve(first,"pair_second")
	await _wash();await _wash()
	parallel=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	preload("res://modes/restaurant/ui/language.gd").install("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":9})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual flower placement")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual day prep")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,5,6][day-1] and Rules.Day.interval(state)==[60.0,58.0,55.0,52.0][day-1],"actual four-day schedule")
		var today:=0
		if day==3:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			check(waits.size()==2 and waits[0].dish!=waits[1].dish,"actual two different seafood orders")
			await _pair(waits[0],waits[1]);today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var g:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn()
			await _normal(g,today%2)
			today+=1
		for i in 2000:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"actual daily guests")
		if errors:break
	check(state.served==20 and served_count==20 and washed>0 and crab_count>0 and lobster_count>0 and rinsed==21 and chopped==crab_count+1 and stage_plate_used and burned and wrong_sink and wrong_table and parallel,"all twenty actual dishes and recovery/parallel")
	print("SEAFOOD TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," crab=",crab_count," lobster=",lobster_count," rinsed=",rinsed," chopped=",chopped)
	game.queue_free();await process_frame;quit(int(errors>0))
