extends "res://tests/restaurant/pizza_touch_service.gd"
## Full actual five-day course, including two completed raw trays staged
## on real counters, then fetched and baked according to current orders.
const Store:=preload("res://modes/restaurant/game/store.gd")
const Pizza:=Tutorial.PizzaLesson
var baseline:=false
var staged_raw_recovered:=false

func _tray_advice(id:int,name:String):
	if not baseline:
		await present(id,"取交接桌的完整烤盘",name)
		return
	var plan:=Pizza.step(state)
	game.room.draw(state,0);game.ui.update(state,game.contexts())
	check(plan.is_empty(),"baseline missing staged raw tray target")
	check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"baseline lacks pooled tray target")
	print("PIZZA BASELINE STAGED RAW target=",plan," HUD=",game.ui.gameplay.get_node("Layout/LessonCoach/Text").text)
	await capture(output_dir,name)

func _parallel(first:Dictionary,second:Dictionary):
	var counter:=station("counter")
	var other_counter:=station("counter",1)
	var oven0:=station("oven")
	var oven1:=station("oven",1)
	check(first.dish!=second.dish,"two actual different waiting orders")
	await _make_tray(first.dish,0)
	use(counter)
	await _make_tray(second.dish,1)
	use(other_counter)
	check(state.hands[0]=="" and state.stations[station("tray")].item=="" and state.stations[station("tray",1)].item=="","both holders genuinely empty")
	check(state.stations[oven0].item=="" and state.stations[oven1].item=="","both actual ovens empty")
	var raw0:int=Menu.item_id(state.stations[counter].item)
	var raw1:int=Menu.item_id(state.stations[other_counter].item)
	check(Pizza._baked_dish(state,state.stations[oven0],raw0)==first.dish and Pizza._baked_dish(state,state.stations[oven1],raw1)==second.dish,"real staged complete trays match both guest orders")
	var take0:=Rules.Cooking.simulate(state,state.stations[counter],"")
	var take1:=Rules.Cooking.simulate(state,state.stations[other_counter],"")
	check(take0.get("hand","")==state.stations[counter].item and take1.get("hand","")==state.stations[other_counter].item,"canonical empty-hand take plans")
	check(not Rules.Cooking.simulate(state,state.stations[oven0],take0.hand).is_empty() and not Rules.Cooking.simulate(state,state.stations[oven1],take1.hand).is_empty(),"actual legal empty oven load plans")
	check(first.left<=second.left,"first waiting guest is actual earlier deadline")
	print("PIZZA ACTUAL STAGED RAW first=",first.dish," second=",second.dish," left=",first.left,"/",second.left," targets=",counter,"/",other_counter," legacy=",Pizza.step(state))
	await _tray_advice(counter,"staged_before" if baseline else "staged_after")
	use(counter)
	check(Menu.item_id(state.hands[0])==raw0 and state.stations[counter].item=="","actual first complete tray retrieved")
	await present(oven0,"配料齐全","load_first")
	use(oven0);_tick(3.0)
	await _tray_advice(other_counter,"second_before" if baseline else "second_after")
	use(other_counter)
	check(Menu.item_id(state.hands[0])==raw1 and state.stations[other_counter].item=="","actual second complete tray retrieved")
	await present(oven1,"配料齐全","load_second")
	use(oven1)
	check(Rules.Cooking.processing(state,state.stations[oven0])>0 and Rules.Cooking.processing(state,state.stations[oven1])>0,"both original ovens really bake")
	staged_raw_recovered=true
	use(station("rack",1));use(other_counter)
	_oven_ready(1)
	check(Pizza._window(state,state.stations[oven0])<Pizza._window(state,state.stations[oven1]),"actual older bake closer to burn")
	await present(other_counter,"先取交接桌净盘","staged_plate")
	use(other_counter);staged_used=true
	var left:=Pizza._window(state,state.stations[oven0])
	_tick(maxf(0.0,left-3.9))
	await present(oven0,"用净盘取出","urgent_oven")
	check(Tutorial.service_step(state).get("urgent",false),"actual older oven urgency")
	use(oven0)
	use(_target(second))
	check(state.hands[0]==first.dish,"wrong different pizza rejected")
	wrong_rejected=true
	await _serve(first,"correct_order")
	use(station("rack"))
	await present(oven1,"用净盘取出","second_oven")
	use(oven1);await _serve(second)
	await _return_tray(0);await _return_tray(1)
	_tick(6.0);await _clean()
	concurrent=true

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	if not args.is_empty() and args[0]!="--baseline":output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	var path:="user://pizza-course6-test-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	var previous:=Store.new(path)
	var records:={"0":{"chapter":1,"days":3,"served":6},"1":{"chapter":2,"days":3,"served":10},"2":{"chapter":3,"days":3,"served":11},"3":{"chapter":4,"days":3,"served":13},"4":{"chapter":5,"days":3,"served":15},"11":{"chapter":9,"days":4,"served":20}}
	check(previous.write("profile",{"best":6,"wins":2,"menus":[2],"themes":[0],"timed_records":{"10/1/2":85},"lesson_records":records}),"prior profile fixture")
	game.store=Store.new(path);game.ui.store=game.store
	game.begin(1,{"mode":"quick","chapter":6,"seed":1})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor");use(decor)
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=state.stations[decor].cell+d
		if game.room.placement_state(0,state,candidate)==game.room.Placement.READY and aim_cell(candidate):break
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual decoration")
	for day in range(1,6):
		if day>1:game.command("advance")
		check(state.phase=="prep" and state.day==day and state.stock==6,"actual daily prep and stock")
		var start:Button
		for node in game.ui._hud_shop.find_children("*","Button",true,false):
			if node.text.contains("开始营业"):start=node;break
		check(is_instance_valid(start),"actual open button")
		start.pressed.emit();await process_frame
		check(state.total==[4,5,6,8,10][day-1] and Rules.Day.interval(state)==[35.0,42.0,50.0,57.0,62.0][day-1] and Rules.Day.patience(state)==[175.0,170.0,165.0,155.0,145.0][day-1],"unchanged schedule and patience")
		var today:=0
		if day==3:
			var first:=_guest();var second:=_other_waiting(first)
			await _parallel(first,second);today=2
		while today<state.total and errors==0:
			var guest:=_guest()
			if guest.is_empty():break
			var side:=0 if state.stations[_target(guest)].cell.x<0 else 1
			if day==1 and today==0:await _burn(guest)
			await _normal(guest,side,"takeaway" if guest.pickup>=0 else ("family" if guest.type=="家庭" else ""))
			today+=1
		for i in 2400:
			if state.phase!="open":break
			await _clean();game.rules.tick(.1)
		check(state.phase==("won" if day==5 else "summary") and today==state.total and state.missed==0,"actual day complete")
		game.screen();await process_frame
		if day<5:check(not Store.new(path).profile.lesson_records.has("5"),"partial days not saved")
		if errors:break
	var reloaded:=Store.new(path)
	check(reloaded.profile.lesson_records.get("5")=={"chapter":6,"days":5,"served":33},"actual final stable stop5 recorded")
	for k in records:check(reloaded.profile.lesson_records.get(k)==records[k],"previous stable record unchanged "+k)
	check(reloaded.profile.best==6 and reloaded.profile.wins==2 and reloaded.profile.timed_records.get("10/1/2")==85,"career unchanged")
	game.ui.store=reloaded;game.ui.tutorial_chapter=6;game.ui.quick();await process_frame
	check(game.ui.root.find_children("*","Label",true,false).any(func(l):return l.text.contains("已完成 · 33/33")),"actual reopened completion")
	await capture(output_dir,"completed")
	check(state.served==33 and served_count==33 and washed>0 and takeouts>0 and families>0 and reservations>0 and counts.size()==3 and concurrent and recovered and staged_used and wrong_rejected and staged_raw_recovered,"full 33 actual dishes, trays and advanced guests")
	print("PIZZA STAGED TRAY TOUCH ",checks," checks ",errors," failures served=",served_count," washes=",washed," takeaway=",takeouts," family=",families," reservation=",reservations," dishes=",counts," baseline=",baseline)
	game.queue_free();await process_frame;quit(int(errors>0))
