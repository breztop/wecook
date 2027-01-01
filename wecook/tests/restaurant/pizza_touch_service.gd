extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Actual five-day touchscreen order and cooking run; adjacent legal
## placements isolate input targeting. Continuous walking is tested by LAN.
var washed:=0
var served_count:=0
var takeouts:=0
var families:=0
var reservations:=0
var counts:Dictionary={}
var concurrent:=false
var recovered:=false
var staged_used:=false
var wrong_rejected:=false
var swap_seen:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _ingredients(dish:String)->Array:
	var ingredients:=["dough","redfruit","cheese"]
	if dish==Menu.key(Menu.I.SALAMI_PIZZA_DISH):ingredients.append("link")
	if dish==Menu.key(Menu.I.CHICKEN_PIZZA_DISH):ingredients.append("hen")
	return ingredients

func _make_tray(dish:String,side:int):
	var board:=station("board",side)
	var tray:=station("tray",side)
	for raw in _ingredients(dish):
		use(station(raw,side if raw in ["dough","redfruit","cheese"] else 0))
		use(board);hold_work(board,Menu.rules(3).chop_time);use(board)
		use(tray)
	use(tray)
	check(Menu.item_id(state.hands[0]) in Menu.State.TRAYS,"actual full tray")

func _target(g:Dictionary)->int:
	return g.pickup if g.pickup>=0 else g.table

func _guest()->Dictionary:
	for i in 2400:
		for g in state.guests:
			if g.state=="wait":return g
		for g in state.guests:
			if g.state!="order":continue
			var target:=_target(g)
			if game.rules.customers.party(state,g).any(func(member):return member.state=="enter"):continue
			use(target)
			if g.state=="wait":return g
		game.rules.tick(.1)
	check(false,"actual guest seated/order accepted")
	return {}

func _other_waiting(first:Dictionary)->Dictionary:
	for i in 1600:
		for g in state.guests:
			if g.state=="wait" and g!=first:return g
		for g in state.guests:
			if g.state!="order":continue
			if game.rules.customers.party(state,g).any(func(member):return member.state=="enter"):continue
			use(_target(g))
			if g.state=="wait" and g!=first:return g
		game.rules.tick(.1)
	check(false,"actual second waiting guest")
	return {}

func _oven_ready(side:int):
	var oven:Dictionary=state.stations[station("oven",side)]
	_tick(maxf(0.0,Menu.rules(3).bake_time-oven.time)+.1)
	check(Menu.item_id(oven.item) in [Menu.I.HOT_PIZZA,Menu.I.HOT_SALAMI_PIZZA,Menu.I.HOT_CHICKEN_PIZZA],"actual pizza baked")

func _serve(g:Dictionary,show:=""):
	check(state.hands[0]==g.dish,"actual matching pizza")
	await present(_target(g),"送到已点餐",show)
	var stock:int=state.stock
	counts[g.dish]=counts.get(g.dish,0)+1
	if g.pickup>=0:takeouts+=1
	if g.type=="家庭":families+=1
	if g.type=="预约":reservations+=1
	use(_target(g))
	check(state.hands[0]=="","actual dish delivered")
	if g.pickup>=0:check(state.stock==stock+1,"takeaway returns plate immediately")
	served_count+=1

func _return_tray(side:int,show:=""):
	var oven:=station("oven",side)
	use(oven)
	check(state.hands[0]==Menu.key(Menu.I.TRAY_0),"actual empty tray taken")
	if not show.is_empty():await present(station("tray",side),"将空烤盘放回烤盘台",show)
	use(station("tray",side))
	check(state.hands[0]=="" and state.stations[station("tray",side)].item==Menu.key(Menu.I.TRAY_0),"actual empty tray returned")

func _clean():
	if state.phase!="open":return
	for i in state.stations.size():
		if state.stations[i].kind!="table" or state.stations[i].item!="dirty":continue
		use(i)
		var sink:=station("sink")
		await present(sink,"放入水槽")
		use(sink)
		var before:int=state.stock
		hold_work(sink,Menu.rules(3).wash_time)
		if state.phase!="open":return # end-of-day may interrupt the last wash
		check(state.stock==before+1 and state.stations[sink].item=="","actual washed plate returned")
		washed+=1

func _normal(g:Dictionary,side:int,show:=""):
	await _make_tray(g.dish,side)
	var oven:=station("oven",side)
	use(oven);use(station("rack",side));_oven_ready(side)
	await present(oven,"用净盘取出","ready" if not show.is_empty() else "")
	use(oven)
	var pass_id:=station("counter")
	var first_swap:bool=not swap_seen and state.stations[pass_id].item==""
	if first_swap:
		use(pass_id);use(station("rack",side))
		var stock:int=state.stock
		check(state.hands[0]=="plate" and state.stations[pass_id].item==g.dish,"actual finished pizza and carried clean plate")
		var legal:=Rules.Cooking.simulate(state,state.stations[pass_id],"plate")
		check(legal.get("hand","")==g.dish and legal.get("item","")=="plate","canonical plate swap")
		if not output_dir.is_empty():
			await create_timer(2.0).timeout
			check(aim_cell(state.stations[pass_id].cell,pass_id),"real pass aim")
		await present(pass_id,"用净盘交换披萨","plate_swap")
		use(pass_id)
		check(state.hands[0]==g.dish and state.stations[pass_id].item=="plate" and state.stock==stock,"actual pizza exchanged without losing plate")
		swap_seen=true
	await _serve(g,show)
	if first_swap:
		use(pass_id);use(station("rack",side))
		check(state.hands[0]=="" and state.stations[pass_id].item=="","retained plate returned")
	await _return_tray(side)
	_tick(6.0)
	await _clean()

func _burn(g:Dictionary):
	var oven:=station("oven")
	await _make_tray(g.dish,0);use(oven)
	_tick(Menu.rules(3).bake_time+Menu.rules(3).burn_grace+.1)
	check(state.stations[oven].item==Menu.key(Menu.I.BURNT_TRAY),"actual burnt tray")
	await present(oven,"取回空烤盘","burnt")
	await _return_tray(0,"return_tray")
	recovered=true

func _parallel(first:Dictionary,second:Dictionary):
	var counter:=station("counter")
	var other_counter:=station("counter",1)
	var oven0:=station("oven")
	var oven1:=station("oven",1)
	# Stage one complete tray before the second batch is made. The
	# two actual ovens then begin heating a few seconds apart.
	await _make_tray(first.dish,0)
	use(counter)
	await _make_tray(second.dish,1)
	use(oven1);_tick(3.0)
	use(counter);use(oven0)
	check(Rules.Cooking.processing(state,state.stations[oven0])>0 and Rules.Cooking.processing(state,state.stations[oven1])>0,"both actual ovens heating concurrently")
	use(station("rack",1));use(other_counter)
	_oven_ready(0)
	check(Tutorial.PizzaLesson._window(state,state.stations[oven1])<Tutorial.PizzaLesson._window(state,state.stations[oven0]),"actual older oven closer to burn")
	await present(other_counter,"先取交接桌净盘","staged_plate")
	use(other_counter);staged_used=true
	var left:=Tutorial.PizzaLesson._window(state,state.stations[oven1])
	_tick(maxf(0.0,left-3.9))
	await present(oven1,"用净盘取出","urgent_oven")
	check(Tutorial.service_step(state).get("urgent",false),"actual urgent oven shared marker")
	use(oven1)
	# A staged pizza must not distract the held-plate chef from the
	# other real oven once it reaches the existing 4s urgent window.
	use(counter);use(station("rack"))
	_tick(maxf(0.0,Tutorial.PizzaLesson._window(state,state.stations[oven0])-3.9))
	await present(oven0,"用净盘取出","urgent_before_swap")
	check(Tutorial.service_step(state).get("urgent",false),"urgent oven wins over legal staged swap")
	use(counter)
	check(state.hands[0]==second.dish and state.stations[counter].item=="plate","staged pizza still swappable")
	if first.dish!=second.dish:
		use(_target(first))
		check(state.hands[0]==second.dish,"wrong different pizza rejected and retained")
		wrong_rejected=true
	await _serve(second,"correct_order")
	# No further simulated time before the already-ready other oven.
	use(counter);await present(oven0,"用净盘取出","second_oven")
	use(oven0);await _serve(first)
	await _return_tray(0);await _return_tray(1)
	_tick(6.0);await _clean()
	concurrent=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":6,"seed":1})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration")
	for day in range(1,6):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual daily preparation")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,6,8,10][day-1] and Rules.Day.interval(state)==[35.0,42.0,50.0,57.0,62.0][day-1],"unchanged daily schedule")
		var today:=0
		if day==3:
			var first:=_guest();var second:=_other_waiting(first)
			await _parallel(first,second)
			today=2
		while today<state.total and errors==0:
			var guest:=_guest()
			if guest.is_empty():break
			var side:=0 if state.stations[_target(guest)].cell.x<0 else 1
			if day==1 and today==0:await _burn(guest)
			await _normal(guest,side,"takeaway" if guest.pickup>=0 else ("family" if guest.type=="家庭" else ""))
			today+=1
		for i in 2400:
			if state.phase!="open":break
			await _clean()
			game.rules.tick(.1)
		check(state.phase==("won" if day==5 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"all daily guests")
		if errors:break
	check(state.served==33 and served_count==33 and washed>0 and takeouts>0 and families>0 and reservations>0 and counts.size()==3 and concurrent and recovered and staged_used and wrong_rejected and swap_seen,"all 33 actual dishes including advanced guests, two ovens and tray recovery")
	print("PIZZA TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," takeaway=",takeouts," family=",families," reservation=",reservations," dishes=",counts)
	game.queue_free();await process_frame;quit(int(errors>0))
