extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Full three-day actual touch, including a rice-only second plate, merged
## with a staged fish/nori plate; the spare plate is physically reused.
var washed:=0
var served_count:=0
var sashimi:=0
var sushi:=0
var merged:=false
var reused:=false
var pan_recovered:=false
var wrong_rejected:=false

func _tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

func _rice():
	use(station("rice"));use(station("stove"))
	check(state.stations[station("stove")].item==Menu.key(Menu.I.POT_RAW),"real raw rice")

func _rice_ready():
	var st:Dictionary=state.stations[station("stove")]
	_tick(maxf(0.0,Menu.rules(5).boil_time-st.time)+.1)
	check(st.item==Menu.key(Menu.I.POT_READY),"real ready rice")

func _fish(with_spare:bool=false):
	var board:=station("board")
	use(station("catch"));use(board)
	hold_work(board,Menu.rules(5).chop_time)
	if with_spare:
		await present(station("counter",1),"先取交接桌净盘","spare_reuse")
		var before:int=state.stock
		use(station("counter",1))
		check(state.stock==before and state.hands[0]=="plate","spare plate reused without rack stock")
		reused=true
	else:use(station("rack"))
	use(board)
	check(state.hands[0]==Menu.key(Menu.I.FISH_PLATE),"actual fish plate")

func _burn():
	var stove:=station("stove")
	_rice()
	# A normal crowded kitchen can have every pass occupied by raw fish.
	# Return the carried clean plate rather than suggesting unusable space.
	var occupied:Array[int]=[]
	for i in state.stations.size():
		if state.stations[i].kind!="counter":continue
		if state.stations[i].item=="":
			use(station("catch"));use(i);occupied.append(i)
		check(state.stations[i].item!="","actual occupied pass")
	var rack:=station("rack")
	use(rack)
	_tick(Menu.rules(5).boil_time+Menu.rules(5).burn_grace+.1)
	check(state.stations[stove].item==Menu.key(Menu.I.POT_BURNT),"real burnt pot")
	use(stove)
	check(state.hands[0]=="plate","burnt pot rejected with clean plate")
	var count:int=state.stock
	var legal:=Rules.Cooking.simulate(state,state.stations[rack],"plate")
	check(legal.get("stock",-1)==count+1 and legal.get("hand","?")=="","canonical rack returns clean plate")
	if not output_dir.is_empty():
		await create_timer(2.0).timeout
		check(aim_cell(state.stations[rack].cell,rack),"actual rack aim")
	await present(rack,"净盘放回盘架","full_pass_burnt")
	use(rack)
	check(state.hands[0]=="" and state.stock==count+1,"real clean plate returned without loss")
	# Clear only the explicitly staged work and replay the established
	# empty-pass branch to preserve both recovery options in one test.
	for i in occupied:
		use(i);use(station("trash"))
		check(state.stations[i].item=="" and state.hands[0]=="","actual raw prep cleared")
	use(rack)
	check(state.hands[0]=="plate" and state.stock==count,"same plate still available")
	var prep:=station("counter")
	await present(prep,"手中物品先放空桌","preserve_plate")
	use(prep)
	await present(stove,"空手取出焦锅","burnt_pot")
	use(stove)
	await present(station("trash"),"保留空锅","trash")
	use(station("trash"))
	check(state.hands[0]==Menu.key(Menu.I.POT),"real pot retained")
	await present(stove,"将空锅放回煮饭台","return_pot")
	use(stove)
	check(state.stations[stove].item==Menu.key(Menu.I.POT) and state.stations[prep].item=="plate","pot restored and clean plate preserved")
	pan_recovered=true

func _two_plates():
	var stove:=station("stove")
	var assembly:=station("counter",1)
	_rice()
	# Reuse the staged plate from the burn recovery for the fish half.
	var board:=station("board")
	use(station("catch"));use(board)
	hold_work(board,Menu.rules(5).chop_time)
	await present(station("counter"),"先取交接桌净盘")
	use(station("counter"));use(board)
	await present(station("nori"),"先取海苔")
	use(station("nori"))
	check(state.hands[0]==Menu.key(Menu.I.FISH_NORI),"actual fish/nori partial")
	use(assembly)
	_rice_ready()
	await present(assembly,"取鱼肉海苔盘再组合","staged_half")
	# Two-plate route is an alternative when a second plate is already
	# being used; demonstrate the legal merge and clean-plate recovery.
	use(station("rack"));use(stove)
	check(state.hands[0]==Menu.key(Menu.I.RICE_PLATE),"actual rice-only plate")
	var before:int=state.stock
	await present(assembly,"两盘可组合寿司","two_plate_merge")
	use(assembly)
	check(state.hands[0]==Menu.key(Menu.I.FISH_ROLL) and state.stations[assembly].item=="plate" and state.stock==before,"actual roll and spare plate conserved")
	merged=true

func _normal(roll:bool,spare:bool=false,reverse:bool=false):
	if roll:_rice()
	await _fish(spare)
	if roll:
		if reverse:
			_rice_ready()
			use(station("stove"))
			check(state.hands[0]==Menu.key(Menu.I.FISH_RICE),"actual rice-first partial")
			await present(station("nori"),"将海苔加入鱼肉米饭盘","rice_first")
			use(station("nori"))
		else:
			await present(station("nori"),"先取海苔")
			use(station("nori"));_rice_ready()
			await present(station("stove"),"米饭已熟","nori_first")
			use(station("stove"))
	check(state.hands[0]==Menu.key(Menu.I.FISH_ROLL if roll else Menu.I.FISH_PLATE),"actual complete fish dish")

func _serve(table:int,shown:=""):
	var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
	check(state.hands[0]==guest.dish,"actual matching dish")
	await present(table,"送到已点餐",shown)
	if guest.dish==Menu.key(Menu.I.FISH_ROLL):sushi+=1
	else:sashimi+=1
	use(table)
	check(state.hands[0]=="","actual dish served")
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
	hold_work(sink,Menu.rules(5).wash_time)
	check(state.stock==before+1 and state.stations[sink].item=="","actual wash restored stock")
	washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":5})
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
		check(state.total==[4,5,6][day-1] and Rules.Day.interval(state)==[30.0,26.0,22.0][day-1],"unchanged daily schedule")
		var today:=0
		if day==2:
			var t1:=customer();use(t1)
			var t2:=customer();use(t2)
			var orders:Array=state.guests.filter(func(g):return g.state=="wait")
			check(orders.size()==2 and orders.any(func(g):return g.dish==Menu.key(Menu.I.FISH_PLATE)) and orders.any(func(g):return g.dish==Menu.key(Menu.I.FISH_ROLL)),"two distinct real orders")
			var fish_table:int=orders.filter(func(g):return g.dish==Menu.key(Menu.I.FISH_PLATE))[0].table
			var roll_table:int=orders.filter(func(g):return g.dish==Menu.key(Menu.I.FISH_ROLL))[0].table
			await _normal(false)
			use(roll_table)
			check(state.hands[0]==Menu.key(Menu.I.FISH_PLATE),"wrong dish rejected and retained")
			wrong_rejected=true
			await _serve(fish_table,"sashimi_target")
			await _wash()
			await _burn()
			await _two_plates()
			await _serve(roll_table,"roll_target")
			await _wash()
			today=2
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
			var roll:bool=guest.dish==Menu.key(Menu.I.FISH_ROLL)
			var spare:bool=state.stations[station("counter",1)].item=="plate"
			await _normal(roll,spare,day==3)
			await _serve(table)
			await _wash()
			today+=1
		for i in 1800:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==3 else "summary"),"actual day result")
		check(today==state.total and state.missed==0,"actual daily orders")
		if errors:break
	check(state.served==15 and served_count==15 and washed==15 and sashimi>0 and sushi>0 and merged and reused and pan_recovered and wrong_rejected,"all 15 dishes, washes, two-plate merge and reuse")
	print("SUSHI TOUCH ",checks," checks ",errors," failures; served=",served_count," washes=",washed," sashimi=",sashimi," sushi=",sushi)
	game.queue_free();await process_frame;quit(int(errors>0))
