extends "res://tests/restaurant/opening_service_guide_touch.gd"
## All eleven orders via real touch/hand/work actions at legal adjacent
## cells. Continuous physical walking is separately verified by LAN.
const Fry:=Tutorial.FryLesson
var washed:=0
var served_count:=0
var burned_recovered:=false
var next_batch:=false
var ordered_pair:=false
func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _chop():
	var board:=station("board")
	use(station("potato"));use(board)
	hold_work(board,Menu.rules(8).chop_time)
	use(board)
	check(state.hands[0]==Menu.key(Menu.I.CUT_POTATO),"actual cut potato")

func _meter(fryer:int,ready:bool,urgent:=false):
	game.room.draw(state,0)
	var meter:MeshInstance3D=game.room.stations[fryer].meter
	check(meter.visible,"actual fryer progress visible")
	var color:Color=meter.material_override.albedo_color
	if ready:
		var left:=Fry.remaining(state,state.stations[fryer])
		check(left>=0.0 and is_equal_approx(meter.scale.x,clampf(left/Menu.rules(8).burn_grace,.03,1.0)),"real ready window remaining meter ratio")
		check(color.is_equal_approx(Color("#ff786a") if urgent else Color("#ffd36b")),"actual danger color")
		if urgent:
			var guide:Node3D=game.room.opening_service_guide
			var display:MultiMeshInstance3D=guide.get_child(0)
			check(display.multimesh.mesh.material.albedo_color.is_equal_approx(Color("#ff786a")),"same shared marker urgency tint")
	else:
		check(color.is_equal_approx(Color("#8ef1d8")),"raw heat green")

func _load(buffered:bool):
	var fryer:=station("fryer")
	if buffered:
		use(station("counter"))
	else:_chop()
	use(fryer)
	check(state.stations[fryer].item==Menu.key(Menu.I.CUT_POTATO),"actual oil batch loaded")

func _wait_hot():
	var fryer:=station("fryer")
	var remaining:=maxf(0.0,Menu.rules(8).cook_time-state.stations[fryer].time)
	_tick(remaining+.02)
	check(state.stations[fryer].item==Menu.key(Menu.I.HOT_POTATO),"actual ready fryer")

func _burn_and_recover():
	var fryer:=station("fryer")
	var counter:=station("counter")
	var rack:=station("rack")
	_load(false)
	await present(-1,"油炸中","heating")
	_meter(fryer,false)
	use(rack);use(counter)
	_wait_hot()
	await present(counter,"取空桌净盘","ready")
	_meter(fryer,true,false)
	var first:=Fry.step(state)
	var elapsed_window:float=Fry.remaining(state,state.stations[fryer])
	_tick(maxf(0.0,elapsed_window-3.9))
	var later:=Fry.step(state)
	check(first.args[0]>later.args[0] and later.args[0]<=4 and later.urgent,"actual countdown changed without item change")
	await present(counter,"秒内取空桌净盘","urgent")
	_meter(fryer,true,true)
	use(counter)
	await present(fryer,"拿盘装盘","urgent_plate")
	_tick(Fry.remaining(state,state.stations[fryer])+.1)
	check(Menu.item_id(state.stations[fryer].item) in Menu.State.BURNT,"real burn threshold")
	use(fryer)
	check(state.hands[0]=="plate","burnt batch cannot consume actual clean plate")
	await present(counter,"净盘先放空桌","burn_recovery")
	use(counter)
	await present(fryer,"空手取出","burnt")
	use(fryer)
	check(Menu.item_id(state.hands[0]) in Menu.State.BURNT,"actual burnt potato picked up")
	await present(station("trash"),"丢进垃圾桶","trash")
	use(station("trash"))
	check(state.hands[0]=="" and state.stations[fryer].item=="" and state.stations[counter].item=="plate","burn discarded, staged clean plate preserved")
	_load(false)
	await present(counter,"取空桌净盘")
	use(counter)
	_wait_hot()
	await present(fryer,"薯条已炸好")
	use(fryer)
	check(state.hands[0]==Menu.key(Menu.I.FRIES_DISH),"real recovered plated fries")
	burned_recovered=true

func _normal(buffered:bool,prep_next:bool=false):
	var fryer:=station("fryer")
	var counter:=station("counter")
	_load(buffered)
	if prep_next:
		_chop()
		_wait_hot()
		await present(counter,"土豆先放空桌","ready_buffer")
		use(counter)
		check(state.stations[counter].item==Menu.key(Menu.I.CUT_POTATO),"next real pre-cut batch preserved")
		next_batch=true
	use(station("rack"))
	_wait_hot()
	await present(fryer,"薯条已炸好")
	use(fryer)
	check(state.hands[0]==Menu.key(Menu.I.FRIES_DISH),"every batch actual shared fryer dish")

func _serve(table:int,shown:bool=false):
	var plan:=Fry.step(state)
	check(plan.target==table,"real least-time-remaining guest target")
	await present(table,"薯条已装盘","order_priority" if shown else "")
	use(table)
	check(state.hands[0]=="","real fries served")
	served_count+=1

func _wash():
	var table:=dirty_table()
	if table<0:return
	use(table)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	await present(sink,"长按交互键清洗","new_sink" if washed==0 else "")
	var stock:int=state.stock
	hold_work(sink,Menu.rules(8).wash_time)
	check(state.stock==stock+1 and state.stations[sink].item=="","real clean plate restored")
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if "--chapter=11" in args:
		await _twin_run(args);return
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":3})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration placement")
	for day in range(1,4):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual daily preparation")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[3,4,4][day-1] and Rules.Day.interval(state)==[35.0,29.0,21.0][day-1],"unchanged daily guests and intervals")
		if day==1:await capture(output_dir,"prep_open")
		var today:=0
		if day==3:
			var one:=customer()
			if one<0:break
			use(one)
			var two:=customer()
			if two<0:break
			use(two)
			var first_wait:Dictionary={}
			for g in state.guests:
				if g.state=="wait" and (first_wait.is_empty() or g.left<first_wait.left):first_wait=g
			check(first_wait.table in [one,two],"two actual wait deadlines")
			var first:int=first_wait.table
			var second:=two if first==one else one
			await _normal(false)
			await _serve(first,true)
			await _normal(false)
			await _serve(second)
			await _wash();await _wash()
			today=2;ordered_pair=true
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			if day==1 and today==0:await _burn_and_recover()
			else:
				var buffered:bool=state.stations[station("counter")].item==Menu.key(Menu.I.CUT_POTATO)
				await _normal(buffered,day==2 and today==0)
			if day==1 and today==0:
				var pass_id:=station("counter",1)
				use(pass_id);use(station("rack"))
				await present(pass_id,"用净盘交换薯条","plate_swap")
				use(pass_id)
				check(state.hands[0]==Menu.key(Menu.I.FRIES_DISH) and state.stations[pass_id].item=="plate","real fries swap preserves second clean plate")
				await _serve(table)
				use(pass_id);use(station("rack"))
				check(state.hands[0]=="" and state.stations[pass_id].item=="","spare clean plate returned")
			else:await _serve(table)
			await _wash()
			today+=1
		for i in 1200:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary"),"actual daily end")
		check(today==state.total and state.missed==0,"all daily customers")
		if errors:break
	check(state.served==11 and served_count==11 and washed==11 and burned_recovered and next_batch and ordered_pair,"all three days, eleven real dishes and washes")
	print("FRIES TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed)
	game.queue_free();await process_frame;quit(int(errors>0))


# Twin course uses the same real touch buttons and legal approach cells.
# Distinct fryer timers are tested against the shared food rules, not the
# restaurant display's own ready-window function.
func _twin_window(fryer:int)->float:
	return Menu.State.FoodRules.remaining_heat(Rules.Cooking.slot_for(state,state.stations[fryer]),Menu.rules(8),true)

func _twin_meter(fryer:int,urgent:bool):
	var meter:MeshInstance3D=game.room.stations[fryer].meter
	var left:=_twin_window(fryer)
	check(left>0.0 and (left<=4.0)==urgent,"actual independent fryer window")
	check(meter.visible,"actual completed fryer retains countdown bar")
	check(is_equal_approx(meter.scale.x,clampf(left/Menu.rules(8).burn_grace,.03,1.0)),"actual remaining heat bar ratio")
	check(meter.material_override.albedo_color.is_equal_approx(Color("#ff786a") if urgent else Color("#ffd36b")),"actual independent danger color")

func _twin_batch(chicken:bool,side:int)->int:
	var board:=station("board",side)
	use(station("hen" if chicken else "potato"));use(board)
	hold_work(board,Menu.rules(8).chop_time);use(board)
	check(state.hands[0]==Menu.key(Menu.I.CUT_CHICKEN if chicken else Menu.I.CUT_POTATO),"actual cut ingredient")
	var fryer:=station("fryer",side)
	use(fryer)
	check(state.stations[fryer].item==Menu.key(Menu.I.CUT_CHICKEN if chicken else Menu.I.CUT_POTATO),"actual distinct fryer batch")
	return fryer

func _twin_run(args:PackedStringArray):
	for arg in args:
		if not arg.begins_with("--"):output_dir=arg
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":11})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual decoration placement")
	var total:Dictionary={}
	var distinct:=false
	var rack:=station("rack")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual day preparation")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual start button")
		start.pressed.emit();await process_frame
		check(state.total==[5,6,7,8][day-1] and Rules.Day.interval(state)==[37.0,40.0,43.0,42.0][day-1],"actual unchanged menu and solo interval")
		var today:=0
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			var dish:=Menu.item_id(guest.dish)
			var combo:=dish==Menu.I.COMBO_DISH
			var first:=_twin_batch(dish==Menu.I.NUGGETS_DISH,0)
			var second:=_twin_batch(true,1) if combo else -1
			var last:=second if combo else first
			_tick(maxf(0.0,Menu.rules(8).cook_time-state.stations[last].time)+.1)
			check(Menu.item_id(state.stations[first].item) in [Menu.I.HOT_CHICKEN,Menu.I.HOT_POTATO],"actual first hot batch")
			if combo:check(state.stations[second].item==Menu.key(Menu.I.HOT_CHICKEN),"actual second hot batch")
			if combo and not distinct:
				var early:=_twin_window(first)
				var late:=_twin_window(second)
				check(early>4.0 and late>early,"both real hot batches initially safe, distinct clocks")
				game.room.draw(state,0);game.ui.update(state,game.contexts())
				_twin_meter(first,false);_twin_meter(second,false)
				await capture(output_dir,"twin_ready")
				_tick(early-3.5)
				game.room.draw(state,0);game.ui.update(state,game.contexts())
				print("TWIN FRY METER raw remaining=",_twin_window(first),"/",_twin_window(second)," visible=",game.room.stations[first].meter.visible,"/",game.room.stations[second].meter.visible)
				_twin_meter(first,true);_twin_meter(second,false)
				await capture(output_dir,"twin_urgent")
				distinct=true
			use(rack);use(first)
			if combo:
				game.room.draw(state,0)
				check(not game.room.stations[first].meter.visible,"plated fryer clears meter")
				use(second)
			check(state.hands[0]==guest.dish,"actual matching fried dish")
			use(table)
			check(state.hands[0]=="","actual service")
			total[guest.dish]=total.get(guest.dish,0)+1
			served_count+=1;today+=1
			var dirty:=dirty_table()
			if dirty<0:break
			use(dirty);use(station("sink"))
			var stock:int=state.stock
			hold_work(station("sink"),Menu.rules(8).wash_time)
			if state.phase=="open" or state.stock>stock:
				check(state.stock==stock+1,"actual wash recovered one plate")
				washed+=1
		for i in 2200:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual day result")
		check(today==state.total and state.missed==0,"all actual guests served")
		if errors:break
	check(distinct and served_count==26 and total.size()==3 and washed>=20,"complete twin course and independent meters")
	await capture(output_dir,"twin_completed")
	print("TWIN FRY TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," dishes=",total)
	game.queue_free();await process_frame;quit(int(errors>0))
