extends "res://tests/restaurant/opening_service_guide_touch.gd"
## Full four-day actual touch sequence, canonical two-part preparation.
const Store:=preload("res://modes/restaurant/game/store.gd")
var served:=0
var washed:=0
var dishes:Dictionary={}
var checked_wrong:=false
var staged:=false
var baseline:=false
var swaps:Dictionary={}

func tick(seconds:float):
	for i in ceili(seconds/.1):game.rules.tick(.1)

# Start the filling first so both appliances are ready but pan is
# nearer to burning. All inputs, waiting time and plate moves are real.
func urgent_wrap(g:Dictionary,source:int):
	var rice:=station("rice");var stove:=station("stove");var board:=station("board")
	var rack:=station("rack");var wrap:=station("wrap");var pan:=station("grill");var pass_id:=station("counter")
	use(source);use(board);hold_work(board,Menu.rules(1).chop_time);use(board);use(pan)
	tick(Menu.rules(1).cook_time+.1)
	use(rice);use(stove)
	tick(Menu.rules(1).boil_time+.1)
	var w:=Tutorial.WrapLesson._heat_window(state,state.stations[pan])
	check(w>4.0 and Tutorial.service_step(state).get("message","").contains("米饭已煮熟"),"normal rice-first before urgency threshold")
	tick(maxf(0.0,w-3.0))
	var plate:=Menu.key(Menu.I.PLATE)
	var legal_pan:=Rules.Cooking.simulate(state,state.stations[pan],plate)
	var legal_rice:=Rules.Cooking.simulate(state,state.stations[stove],plate)
	var pan_left:=Tutorial.WrapLesson._heat_window(state,state.stations[pan])
	var rice_left:=Tutorial.WrapLesson._heat_window(state,state.stations[stove])
	check(legal_pan.get("hand","")!=plate and not legal_pan.is_empty() and legal_rice.get("hand","")==Menu.key(Menu.I.RICE_PLATE),"both actual appliances legally ready")
	check(pan_left>0.0 and pan_left<=4.0 and rice_left>pan_left,"actual pan urgent before rice")
	print("WRAP EARLIER PAN ",pan_left," rice=",rice_left," guide=",Tutorial.service_step(state))
	await present(rack,"配料已煎熟","urgent_plate")
	use(rack)
	await present(pan,"先装盘暂放","urgent_pan")
	use(pan)
	check(state.hands[0]==legal_pan.hand,"actual hot filling saved")
	use(pass_id);use(rack)
	await present(stove,"用净盘取出");use(stove)
	await present(wrap,"加入饼皮");use(wrap)
	await present(pass_id,"组合卷饼");use(pass_id)
	if state.hands[0]!=g.dish and state.stations[pass_id].item==g.dish:
		check(state.hands[0]==plate,"actual spare plate")
		use(rack);use(pass_id)
	check(state.hands[0]==g.dish,"actual requested wrap assembled after urgent recovery")

func meal(g:Dictionary,show:bool):
	var id:=Menu.item_id(g.dish)
	var source:=station("raw" if id==Menu.I.BEEF_WRAP_DISH else "cap" if id==Menu.I.MUSHROOM_WRAP_DISH else "hen")
	var rice:=station("rice");var stove:=station("stove");var board:=station("board")
	var rack:=station("rack");var wrap:=station("wrap");var pan:=station("grill");var pass_id:=station("counter")
	if state.day==1 and served==0:
		await urgent_wrap(g,source)
	else:
		await present(rice,"取米饭","rice_source" if show else "")
		use(rice);await present(stove,"空锅煮熟","rice_load" if show else "");use(stove)
		await present(source,"标记配料","filling_source" if show else "");use(source)
		await present(board,"放砧板","board_load" if show else "");use(board)
		await present(board,"长按交互键","chop" if show else "")
		hold_work(board,Menu.rules(1).chop_time)
		await present(board,"取切好的配料")
		use(board);await present(pan,"已切配料","pan_load" if show else "");use(pan)
		var cooker:Dictionary=state.stations[stove]
		tick(maxf(0.0,Menu.rules(1).boil_time-cooker.time)+.1)
		check(cooker.item==Menu.key(Menu.I.POT_READY),"actual rice cooked")
		await present(rack,"米饭已煮熟","rice_ready" if show else "")
		use(rack);await present(stove,"用净盘取出");use(stove)
		check(state.hands[0]==Menu.key(Menu.I.RICE_PLATE),"actual rice plate")
		await present(wrap,"加入饼皮","wrap_assembly" if show else "")
		use(wrap)
		check(state.hands[0]==Menu.key(Menu.I.RICE_WRAP_DISH),"actual neutral wrap")
		if show:
			use(pass_id)
			check(state.stations[pass_id].item==Menu.key(Menu.I.RICE_WRAP_DISH),"actual handoff")
			staged=true
			if state.stations[pan].item in [Menu.key(Menu.I.PAN_BEEF),Menu.key(Menu.I.PAN_MUSHROOM),Menu.key(Menu.I.PAN_CHICKEN)]:
				tick(maxf(0.0,Menu.rules(1).cook_time-state.stations[pan].time)+.1)
			await present(pass_id,"取交接桌米饭卷饼","staged_wrap")
			use(pass_id)
		else:
			tick(maxf(0.0,Menu.rules(1).cook_time-state.stations[pan].time)+.1)
		await present(pan,"组合卷饼","combine" if show else "")
		use(pan);check(state.hands[0]==g.dish,"actual requested finished wrap")
	if state.day==4 and not swaps.has(g.dish):
		# A full hand with a clean plate can legally swap with a staged wrap.
		# Keep the extra plate usable instead of forcing two pointless trips.
		use(pass_id);use(rack)
		var before:int=state.stock
		var plate:=Menu.key(Menu.I.PLATE)
		check(state.stations[pass_id].item==g.dish and state.hands[0]==plate,"actual staged wrap and clean plate")
		var plan:=Rules.Cooking.simulate(state,state.stations[pass_id],plate)
		check(plan.get("hand","")==g.dish and plan.get("item","")==plate and plan.get("stock",-1)==before,"legal direct exchange")
		var step:=Tutorial.service_step(state)
		print("WRAP ACTUAL SWAP ",g.dish," target=",pass_id," advice=",step," legal=",plan)
		if baseline:
			check(step.get("target",-1)==pass_id and step.get("message","").contains("熟配料"),"old guide mislabels direct plate exchange as combining filling")
			game.room.draw(state,0);game.ui.update(state,game.contexts())
			await capture(output_dir,"swap_before_"+str(id))
		else:
			await present(pass_id,"用净盘交换卷饼","swap_after_"+str(id))
		use(pass_id)
		check(state.hands[0]==g.dish and state.stations[pass_id].item==plate and state.stock==before,"preserve spare plate through exchange")
		swaps[g.dish]=true
	if not checked_wrong:
		for k in state.stations.size():
			if state.stations[k].kind=="table" and k!=g.table:
				use(k);check(state.hands[0]==g.dish,"wrong table rejects wrap");checked_wrong=true;break
	await present(g.table,"送到标记餐桌","serve" if show else "")
	use(g.table);check(state.hands[0]=="","actual service accepted")
	served+=1;dishes[g.dish]=dishes.get(g.dish,0)+1
	if state.stations[pass_id].item==Menu.key(Menu.I.PLATE):
		var stock:int=state.stock
		use(pass_id);use(rack)
		check(state.hands[0]=="" and state.stock==stock+1,"return the retained clean plate to the rack")

func wash():
	var table:=dirty_table()
	if table<0:return
	use(table)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	if state.guests.all(func(g):return g.state!="wait") or state.stock<=1:
		await present(sink,"长按交互键清洗","wash" if washed==0 else "")
	var before:int=state.stock
	hold_work(sink,Menu.rules(1).wash_time)
	if state.phase!="open" and state.stock==before:return
	check(state.stock==before+1,"actual plate conserved");washed+=1

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://wrap-course10-touch-%d/"%OS.get_process_id()
	var old:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"5":{"chapter":6,"days":5,"served":33},"9":{"chapter":7,"days":4,"served":22},"10":{"chapter":8,"days":4,"served":18},"11":{"chapter":9,"days":4,"served":20}}
	check(Store.new(path).write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":old}),"prior records fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":10})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch);check(state.tutorial_placed,"actual decoration placement")
	await capture(output_dir,"prep")
	for day in range(1,5):
		if day>1:game.screen();game.command("advance")
		check(state.phase=="prep" and state.day==day,"actual day prep")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,6,6][day-1] and Rules.Day.arrival_menu(state).size()==mini(day,3),"actual progressive schedule")
		var today:=0
		while today<state.total and errors==0:
			var table:=customer()
			if table<0:break
			use(table)
			var g:Dictionary=state.guests.filter(func(v):return v.table==table and v.state=="wait")[0]
			await meal(g,today==0)
			today+=1
			await wash()
		for i in 2000:
			if state.phase!="open":break
			game.rules.tick(.1)
		check(state.phase==("won" if day==4 else "summary"),"actual daily result")
		check(today==state.total and state.missed==0,"actual daily guests")
		game.screen();await process_frame
		if day<4:check(not Store.new(path).profile.lesson_records.has("12"),"partial not saved")
		if errors:break
	var saved:=Store.new(path)
	check(saved.profile.lesson_records.get("12")=={"chapter":10,"days":4,"served":21},"actual new stop saved")
	for k in old:check(saved.profile.lesson_records.get(k)==old[k],"old record unchanged "+k)
	check(saved.profile.best==6 and saved.profile.wins==2 and saved.profile.timed_records.get("10/1/2")==85,"career records unchanged")
	game.ui.store=saved;game.ui.tutorial_chapter=10;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 21/21")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==21 and served==21 and washed>0 and dishes.size()==3 and checked_wrong and staged and swaps.size()==3,"all 21 real dishes and all three wrap exchanges")
	print("WRAP TOUCH ",checks," checks ",errors," failures; served=",served," washed=",washed," dishes=",dishes)
	game.queue_free();await process_frame;quit(int(errors>0))
