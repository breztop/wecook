extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Four real days of touch input. Mixed-order pipeline: already-formed
## pork bun reserves its actual order, and a second dough becomes mantou.
var washed:=0
var served_count:=0
var mantou:=0
var pork_bao:=0
var pipeline:=false
var wrong_rejected:=false
var burned_recovered:=false
var stage_plate_used:=false
var same_item_checked:=false
var swapped:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _knead():
	use(station("flour"));use(station("bao_mix"))
	hold_work(station("bao_mix"),Menu.rules(10).mix_time)
	use(station("bao_mix"))
	check(state.hands[0]==Menu.key(Menu.I.BAO_KNEADED),"actual kneaded dough")
	use(station("bao_proof"))

func _filling():
	var board:=station("board")
	use(station("pork"));use(board)
	hold_work(board,Menu.rules(10).chop_time);use(board)
	check(state.hands[0]==Menu.key(Menu.I.CUT_PORK),"actual chopped pork")
	use(station("counter",1))

func _proof():
	var m:Dictionary=state.stations[station("bao_proof")]
	_tick(maxf(0.0,Menu.State.BAO_PROOF_TIME-m.time)+.1)
	check(m.item==Menu.key(Menu.I.BAO_PROOFED),"actual proof complete")
	use(station("bao_proof"))

func _form_pork(check_same:bool=false):
	var roll:=station("bao_roll")
	var form:=station("bao_form")
	await present(roll,"放擀皮台")
	use(roll);hold_work(roll,Menu.State.BAO_ROLL_TIME);use(roll);use(form)
	use(station("counter",1));use(form)
	check(state.stations[form].item==Menu.key(Menu.I.RAW_PORK_BAO),"actual filled raw pork item before shaping")
	if check_same:
		await present(form,"还未完成成形","form_unfinished")
		hold_work(form,.5)
		await present(form,"还未完成成形")
		use(form)
		check(state.hands[0]=="" and state.stations[form].item==Menu.key(Menu.I.RAW_PORK_BAO),"same item before completion cannot be picked")
		hold_work(form,Menu.State.BAO_FORM_TIME)
		await present(form,"成形已完成","form_finished")
		same_item_checked=true
	else:hold_work(form,Menu.State.BAO_FORM_TIME)
	use(form)
	check(state.hands[0]==Menu.key(Menu.I.RAW_PORK_BAO),"actual formed pork bun")

func _shape(pork:bool,check_same:bool=false):
	_knead()
	if pork:_filling()
	_proof()
	if pork:await _form_pork(check_same)
	else:
		await present(station("bao_form"),"做馒头")
		use(station("bao_form"))
		hold_work(station("bao_form"),Menu.State.BAO_FORM_TIME)
		use(station("bao_form"))
		check(state.hands[0]==Menu.key(Menu.I.RAW_MANTOU),"actual formed mantou")

func _steam_ready():
	var m:Dictionary=state.stations[station("steam")]
	_tick(maxf(0.0,Menu.rules(10).steam_time-m.time)+.1)
	check(Menu.item_id(m.item) in Menu.State.BAO_HOT,"actual hot steamed bun")

func _take_plate(staged:bool=false):
	var source:=station("rack")
	if staged:
		for n in 2:
			var id:=station("counter",n)
			if state.stations[id].item=="plate":source=id;break
	if staged:
		await present(source,"取交接桌净盘装盘","staged_plate")
		var before:int=state.stock
		use(source)
		check(state.stock==before,"staged plate avoids rack consumption")
		stage_plate_used=true
	else:use(source)
	await present(station("steam"),"手持净盘")
	use(station("steam"))

func _burn():
	await _shape(false)
	var steam:=station("steam")
	var first:=station("counter")
	use(steam);use(station("rack"))
	_tick(Menu.rules(10).steam_time+Menu.rules(10).burn_grace+.1)
	check(state.stations[steam].item==Menu.key(Menu.I.BAO_BURNT),"actual burned bun")
	use(steam)
	check(state.hands[0]=="plate","burnt food cannot consume plate")
	await present(first,"手中物品先放空桌","burn_plate")
	use(first)
	await present(steam,"空手取走丢弃","burnt")
	use(steam)
	await present(station("trash"),"丢进垃圾桶","trash")
	use(station("trash"))
	check(state.stations[first].item=="plate" and state.stations[steam].item=="" and state.hands[0]=="","burnt bun removed and plate preserved")
	burned_recovered=true

func _serve(g:Dictionary,show:=""):
	check(state.hands[0]==g.dish,"actual matching bun")
	var pass_id:=station("counter")
	var exchange:bool=not swapped and state.stations[pass_id].item==""
	if exchange:
		use(pass_id);use(station("rack"))
		var stock:int=state.stock
		check(state.stations[pass_id].item==g.dish and state.hands[0]=="plate","actual finished bun and held clean plate")
		var legal:=Rules.Cooking.simulate(state,state.stations[pass_id],"plate")
		check(legal.get("hand","")==g.dish and legal.get("item","")=="plate","canonical finished bun exchange")
		if not output_dir.is_empty():
			await create_timer(2.0).timeout
			check(aim_cell(state.stations[pass_id].cell,pass_id),"actual pass aim")
			game._refresh_touch()
		await present(pass_id,"用净盘交换面点","plate_swap")
		use(pass_id)
		check(state.hands[0]==g.dish and state.stations[pass_id].item=="plate" and state.stock==stock,"actual exchange preserves clean plate")
		swapped=true
	await present(g.table,"送到已点餐",show)
	if g.dish==Menu.key(Menu.I.PORK_BAO_DISH):pork_bao+=1
	else:mantou+=1
	use(g.table)
	check(state.hands[0]=="","actual served")
	if exchange:
		use(pass_id);use(station("rack"))
		check(state.hands[0]=="" and state.stations[pass_id].item=="","same spare plate returned")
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
	hold_work(sink,Menu.rules(10).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","actual washed plate")
	washed+=1

func _normal(g:Dictionary,check_same:bool=false):
	var pork:bool=g.dish==Menu.key(Menu.I.PORK_BAO_DISH)
	await _shape(pork,check_same)
	use(station("steam"))
	_steam_ready()
	var staged:bool=state.stations[station("counter")].item=="plate"
	await _take_plate(staged)
	await _serve(g,"pork_target" if pork else "mantou_target")
	await _wash()

func _mixed(pork:Dictionary,plain:Dictionary):
	var first:=station("counter")
	var second:=station("counter",1)
	var form:=station("bao_form")
	var steam:=station("steam")
	# First raw pork bun is already committed to the older pork order.
	await _shape(true,true)
	use(first)
	check(state.stations[first].item==Menu.key(Menu.I.RAW_PORK_BAO),"actual staged pork bun")
	_knead();_proof()
	await present(form,"做馒头","uncovered_order")
	use(form)
	# Start steaming the already-formed pork while working the new
	# plain dough. Real cooker/shape timers advance independently.
	use(first);use(steam)
	await present(form,"还未完成成形")
	hold_work(form,Menu.State.BAO_FORM_TIME)
	await present(form,"先取面点放空桌等待蒸制","parallel_form")
	use(form)
	check(state.hands[0]==Menu.key(Menu.I.RAW_MANTOU),"second dough actually shaped as mantou")
	await present(first,"先放空桌","busy_steam")
	use(first)
	check(state.stations[first].item==Menu.key(Menu.I.RAW_MANTOU),"actual staged second raw bun")
	use(station("rack"));use(second)
	_steam_ready()
	await _take_plate(true)
	use(plain.table)
	check(state.hands[0]==pork.dish,"wrong mantou table rejected")
	wrong_rejected=true
	await _serve(pork,"mixed_pork_target")
	await present(first,"成形已完成","next_mantou")
	use(first);use(steam)
	_steam_ready();await _take_plate()
	await _serve(plain,"mixed_mantou_target")
	await _wash();await _wash()
	pipeline=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":8})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual prep")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[3,4,5,6][day-1] and Rules.Day.interval(state)==[65.0,75.0,72.0,70.0][day-1],"unchanged solo daily schedule")
		var today:=0
		if day==4:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			check(waits.size()==2 and waits[0].dish==Menu.key(Menu.I.PORK_BAO_DISH) and waits[1].dish==Menu.key(Menu.I.MANTOU_DISH),"actual older pork and later mantou orders")
			await _mixed(waits[0],waits[1]);today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var g:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn()
			await _normal(g,not same_item_checked and g.dish==Menu.key(Menu.I.PORK_BAO_DISH))
			today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"all daily guests")
		if errors:break
	check(state.served==18 and served_count==18 and washed==18 and mantou==11 and pork_bao==7 and pipeline and wrong_rejected and burned_recovered and stage_plate_used and same_item_checked and swapped,"full eighteen actual buns and wash/recovery/pipeline")
	print("BAO TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," mantou=",mantou," pork=",pork_bao)
	game.queue_free();await process_frame;quit(int(errors>0))
