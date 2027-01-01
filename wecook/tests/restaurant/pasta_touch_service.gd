extends "res://tests/restaurant/opening_service_guide_touch.gd"
## All four days through actual legal touch targeting and cooking. Test
## wrong sauce preservation, two plated halves, spare plate reuse and
## both cookware recovery paths. Continuous walking is separately LAN.
var washed:=0
var served_count:=0
var counts:Dictionary={}
var wrong_rejected:=false
var wrong_staged:=false
var merged:=false
var reused:=false
var preserved_used:=false
var pot_recovered:=false
var pan_recovered:=false
var swapped:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _source(dish:String)->String:
	match Menu.item_id(dish):
		Menu.I.BEEF_PASTA_DISH:return "raw"
		Menu.I.MUSHROOM_PASTA_DISH:return "cap"
		_:return "redfruit"

func _boil():
	use(station("noodles"));use(station("stove"))
	check(state.stations[station("stove")].item==Menu.key(Menu.I.PASTA_RAW),"real pasta boiling")

func _fry(source:String):
	var board:=station("board")
	use(station(source));use(board)
	hold_work(board,Menu.rules(7).chop_time)
	use(board);use(station("grill"))
	check(Menu.item_id(state.stations[station("grill")].item) in Menu.State.PAN_FOOD.values(),"actual topping in pan")

func _ready(kind:String):
	var m:Dictionary=state.stations[station(kind)]
	var time:float=Menu.rules(7).boil_time if kind=="stove" else Menu.rules(7).cook_time
	_tick(maxf(0.0,time-m.time)+.1)
	check(m.item==Menu.key(Menu.I.PASTA_READY) if kind=="stove" else Menu.item_id(m.item) in Menu.State.FRYING.values(),"actual cooked component")

func _burn(kind:String,source:String):
	if kind=="stove":_boil()
	else:_fry(source)
	var station_id:=station(kind)
	var time:float=Menu.rules(7).boil_time if kind=="stove" else Menu.rules(7).cook_time
	var burnt:=Menu.key(Menu.I.PASTA_BURNT if kind=="stove" else Menu.I.PAN_BURNT)
	var vessel:=Menu.key(Menu.I.POT if kind=="stove" else Menu.I.SKILLET)
	use(station("rack"))
	_tick(time+Menu.rules(7).burn_grace+.1)
	check(state.stations[station_id].item==burnt,"actual burnt cookware")
	use(station_id)
	check(state.hands[0]=="plate","burnt cookware rejects held clean plate")
	var counter:=station("counter")
	await present(counter,"手中物品先放空桌","pot_plate" if kind=="stove" else "pan_plate")
	use(counter)
	await present(station_id,"取出烧焦食物","burnt_pot" if kind=="stove" else "burnt_pan")
	use(station_id)
	await present(station("trash"),"保留空锅","trash" if kind=="stove" else "")
	use(station("trash"))
	check(state.hands[0]==vessel,"actual empty cookware retained")
	await present(station_id,"空锅放回","pot_return" if kind=="stove" else "pan_return")
	use(station_id)
	check(state.stations[station_id].item==vessel and state.stations[counter].item=="plate","actual restored cookware and preserved plate")
	if kind=="stove":pot_recovered=true
	else:pan_recovered=true

func _plate_source()->int:
	for n in 2:
		var id:=station("counter",n)
		if state.stations[id].item=="plate":return id
	return station("rack")

func _normal(guest:Dictionary,reverse:bool=false):
	var sauce_id:=Menu.key(Menu.I.SAUTEED_MUSHROOM_DISH)
	var second:=station("counter",1)
	var reuse_wrong:bool=guest.dish==Menu.key(Menu.I.MUSHROOM_PASTA_DISH) and state.stations[second].item==sauce_id
	_boil()
	if not reuse_wrong:_fry(_source(guest.dish))
	var plate_from:=_plate_source()
	var stock:int=state.stock
	if reverse and not reuse_wrong:
		_ready("grill")
		use(plate_from);use(station("grill"))
		check(Menu.item_id(state.hands[0]) in [Menu.I.SAUCE_DISH,Menu.I.BEEF_DISH,Menu.I.SAUTEED_MUSHROOM_DISH],"actual sauce plate")
		_ready("stove")
		await present(station("stove"),"加入煮好的意面","reverse")
		use(station("stove"))
	else:
		_ready("stove")
		if plate_from!=station("rack"):
			await present(plate_from,"先取交接桌净盘","spare_plate" if merged else "")
		use(plate_from)
		if plate_from!=station("rack") and merged:
			check(state.stock==stock,"returned spare used without rack")
			reused=true
		await present(station("stove"),"用净盘取出")
		use(station("stove"))
		if reuse_wrong:
			await present(second,"两盘可组合意面","preserved_used")
			var before:int=state.stock
			use(second)
			check(state.stations[second].item=="plate" and state.stock==before,"preserved sauce used and spare plate kept")
			preserved_used=true
		else:
			_ready("grill")
			await present(station("grill"),"加入热配料")
			use(station("grill"))
	check(state.hands[0]==guest.dish,"actual final dish matches order")

func _serve(guest:Dictionary,show:=""):
	check(state.hands[0]==guest.dish,"actual matching dish")
	var pass_id:=station("counter")
	var exchange:bool=not swapped and state.stations[pass_id].item==""
	if exchange:
		use(pass_id)
		# Maintain the existing hot-pot collection priority, even with
		# a completed dish waiting on the counter.
		_boil();_ready("stove");use(station("rack"))
		await present(station("stove"),"用净盘取出","hot_before_swap")
		use(station("stove"))
		check(state.hands[0]==Menu.key(Menu.I.PASTA_DISH),"actual hot pasta collected")
		use(station("trash")) # Deliberately clear this test-only extra batch.
		check(state.hands[0]=="plate","clean plate retained after clearing test batch")
		var stock:int=state.stock
		check(state.stations[pass_id].item==guest.dish,"actual finished pasta on pass")
		var legal:=Rules.Cooking.simulate(state,state.stations[pass_id],"plate")
		check(legal.get("hand","")==guest.dish and legal.get("item","")=="plate","canonical finished meal plate exchange")
		if not output_dir.is_empty():
			await create_timer(2.0).timeout
			check(aim_cell(state.stations[pass_id].cell,pass_id),"actual pass aim")
		await present(pass_id,"用净盘交换意面","plate_swap")
		use(pass_id)
		check(state.hands[0]==guest.dish and state.stations[pass_id].item=="plate" and state.stock==stock,"actual exchange retains plate")
		swapped=true
	await present(guest.table,"送到已点餐",show)
	counts[guest.dish]=counts.get(guest.dish,0)+1
	use(guest.table)
	check(state.hands[0]=="","actual served")
	if exchange:
		use(pass_id);use(station("rack"))
		check(state.hands[0]=="" and state.stations[pass_id].item=="","spare plate returned")
	served_count+=1

func _clean():
	_tick(6.0)
	if state.phase!="open":return
	for i in state.stations.size():
		if state.stations[i].kind!="table" or state.stations[i].item!="dirty":continue
		use(i)
		var sink:=station("sink")
		await present(sink,"放入水槽")
		use(sink)
		var before:int=state.stock
		hold_work(sink,Menu.rules(7).wash_time)
		if state.phase!="open":return
		check(state.stock==before+1 and state.stations[sink].item=="","actual wash")
		washed+=1

func _wrong_and_merge(tomato:Dictionary,beef:Dictionary):
	var first:=station("counter")
	var second:=station("counter",1)
	_boil();_fry("cap")
	_ready("stove")
	use(station("rack"));use(station("stove"));use(first)
	_ready("grill")
	await present(station("rack"),"不是当前订单所需，先取净盘暂放","wrong_hot")
	use(station("rack"));await present(station("grill"),"不是当前订单所需，先装盘暂放")
	use(station("grill"))
	check(state.hands[0]==Menu.key(Menu.I.SAUTEED_MUSHROOM_DISH),"real wrong sauce plate")
	await present(second,"当前订单不需要这份配料","wrong_stage")
	use(second)
	check(state.stations[second].item==Menu.key(Menu.I.SAUTEED_MUSHROOM_DISH) and state.stations[first].item==Menu.key(Menu.I.PASTA_DISH),"wrong sauce retained separately from neutral pasta")
	wrong_staged=true
	await present(station("redfruit"),"取当前订单的标记配料","actual_tomato_source")
	_fry("redfruit");_ready("grill")
	use(station("rack"));use(station("grill"))
	var before:int=state.stock
	await present(first,"两盘可组合意面","two_plate_merge")
	use(first)
	check(state.stations[first].item=="plate" and state.stock==before and state.hands[0]==tomato.dish,"actual two plates merged, one spare retained")
	merged=true
	use(beef.table)
	check(state.hands[0]==tomato.dish,"wrong beef table rejected")
	wrong_rejected=true
	await _serve(tomato,"tomato_target")
	await _clean()
	await _normal(beef)
	await _serve(beef,"beef_target")
	await _clean()

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":7})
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
		check(state.total==[4,5,6,7][day-1] and Rules.Day.interval(state)==[44.0,40.0,36.0,34.0][day-1],"unchanged daily schedule")
		var today:=0
		if day==4:
			var t1:=customer();use(t1);var t2:=customer();use(t2)
			var waits:Array=state.guests.filter(func(g):return g.state=="wait")
			var tomato:Dictionary=waits.filter(func(g):return g.dish==Menu.key(Menu.I.TOMATO_PASTA_DISH))[0]
			var beef:Dictionary=waits.filter(func(g):return g.dish==Menu.key(Menu.I.BEEF_PASTA_DISH))[0]
			await _wrong_and_merge(tomato,beef);today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			if day==1 and today==0:await _burn("stove",_source(guest.dish))
			if day==3 and today==0:await _burn("grill",_source(guest.dish))
			await _normal(guest,day==2)
			await _serve(guest,"mushroom_target" if guest.dish==Menu.key(Menu.I.MUSHROOM_PASTA_DISH) else "")
			await _clean()
			today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"all daily guests")
		if errors:break
	check(state.served==22 and served_count==22 and counts.size()==3 and washed>0 and wrong_rejected and wrong_staged and merged and reused and preserved_used and pot_recovered and pan_recovered and swapped,"all 22 actual dishes, preservation, merge and both recovery paths")
	print("PASTA TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," dishes=",counts)
	game.queue_free();await process_frame;quit(int(errors>0))
