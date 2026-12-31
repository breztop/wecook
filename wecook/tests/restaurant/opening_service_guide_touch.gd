extends "res://tests/restaurant/opening_touch_flow.gd"
## Real touchscreen actions and real shared-rule processing. Legal adjacent
## poses isolate targeting/controls; the separate LAN replay walks continuously.
const Opening:=preload("res://modes/restaurant/data/opening_lesson.gd")
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Rules:=preload("res://modes/restaurant/rules/restaurant.gd")
const Map:=Rules.Map
const Menu:=Rules.Menu
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
const Screen:=preload("res://ui/screen_layout.gd")
var game
var state:Dictionary
var output_dir:=""
var checks:=0
var marker:Node3D

func check(ok,title):
	checks+=1
	super.check(ok,title)

func station(kind:String,nth:=0)->int:
	for i in state.stations.size():
		if state.stations[i].kind!=kind:continue
		if nth==0:return i
		nth-=1
	check(false,"missing "+kind)
	return -1

func aim_cell(target:Vector2i,id:=-1)->bool:
	var taken:=Map.occupied(state.stations)
	var routes:=Map.routes(state.stations)
	var chef=game.room.chefs[0]
	for d in Map.DIRECTIONS:
		var at:Vector2i=target+d
		if not Map.BOUNDS.has_point(at) or taken.has(at) or not routes.has(at):continue
		chef.position=Map.world(at)
		chef.face(Vector3(-d.x,0,-d.y))
		var selected:Dictionary=game.room.aim(0,state)
		if (id<0 and selected.cell==target) or selected.id==id:return true
	return false

func use(id:int):
	check(id>=0 and aim_cell(state.stations[id].cell,id),"actual legal target "+state.stations[id].kind)
	tap(game.controls.touch)

func hold_work(id:int,seconds:float):
	check(aim_cell(state.stations[id].cell,id),"actual work aim")
	var pad=game.controls.touch
	touch(5,pad.buttons[&"use_station"],true)
	check(game.controls.work(0),"actual held touch")
	for i in ceili((seconds+.06)/.05):
		game.drive(0,Vector2.ZERO,game.controls.work(0),.05)
		game.rules.tick(.05)
	touch(5,pad.buttons[&"use_station"],false)
	game.drive(0,Vector2.ZERO,false,.05)
	check(not game.controls.work(0),"touch release")

func layout_ok():
	var panel:Control=game.ui.gameplay.get_node("Layout/LessonCoach")
	var safe:=Screen.safe_rect(game.ui.root)
	var rect:=panel.get_global_rect()
	check(safe.encloses(rect),"service hint inside usable screen")
	check(not rect.intersects(game.ui._hud_right.get_global_rect()),"service hint avoids right controls")
	if is_instance_valid(game.ui._hud_shop) and game.ui._hud_shop.visible:
		check(not rect.intersects(game.ui._hud_shop.get_global_rect()),"service hint avoids prep controls")

func present(target:int,token:String,name:=""):
	game.room.draw(state,0)
	game.ui.update(state,game.contexts())
	var step:=Tutorial.service_step(state)
	check(step.get("target",-2)==target,"plan actual station %d got %s"%[target,step])
	check(Tutorial.hint(state).contains(token),"specific advice "+Tutorial.hint(state)+" expected "+token)
	check(game.ui.gameplay.get_node("Layout/LessonCoach/Text").text==Tutorial.hint(state,true),"actual HUD agrees with localized shared interaction key")
	for ch in Tutorial.hint(state):check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"font glyph "+ch)
	TranslationServer.set_locale("en")
	var message:=Tutorial.hint(state,true)
	check(not message.is_empty() and message.to_utf8_buffer().size()==message.length(),"actual localized English")
	TranslationServer.set_locale("zh_CN")
	if target>=0:
		var node:Node3D=game.room.opening_service_guide
		check(is_instance_valid(node) and node.visible,"real visible station guide")
		if marker==null:marker=node
		check(is_same(marker,node),"one reused marker")
		check(node.get_child_count()==2 and node.find_children("*","CollisionObject3D",true,false).is_empty(),"two visual submissions, no collision")
		var blocks:=Map.blocks(state.stations[target])
		var cell:=Vector2(blocks[0])
		if blocks.size()>1:cell=(cell+Vector2(blocks[1]))*.5
		check(node.position.is_equal_approx(Map.world(cell)),"marker aligned with actual footprint")
	else:
		check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"no irrelevant target marker")
	await process_frame
	layout_ok()
	if not name.is_empty():await capture(output_dir,name)

func customer()->int:
	for i in 900:
		for guest in state.guests:
			if guest.state=="order":return guest.table
		game.rules.tick(.1)
	check(false,"seated guest reached")
	return -1

func dirty_table()->int:
	for i in 200:
		for k in state.stations.size():
			if state.stations[k].kind=="table" and state.stations[k].item=="dirty":return k
		game.rules.tick(.1)
	check(false,"actual dirty plate at table")
	return -1

func cook_first(table:int,early_plate:bool,show:bool):
	var rack:=station("rack")
	var board:=station("board")
	var lettuce:=station("lettuce")
	var counter:=station("counter")
	await present(table,"点餐","order" if show else "")
	use(table)
	await present(lettuce,"取生菜","source" if show else "")
	if early_plate:
		use(rack)
		await present(counter,"净盘先放空桌","recovery" if show else "")
		use(counter)
		await present(lettuce,"取生菜")
	use(lettuce)
	await present(board,"砧板")
	use(board)
	await present(board,"长按交互键","work" if show else "")
	hold_work(board,Menu.rules(2).chop_time)
	await present(counter if early_plate else rack,"净盘","plate" if show else "")
	use(counter if early_plate else rack)
	await present(board,"装盘")
	use(board)
	check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH),"actual shared salad")
	if early_plate:
		# A finished salad staged on the counter can be collected even with
		# a second clean plate in hand; use the real shared swap, not a reset.
		use(counter)
		use(rack)
		check(state.hands[0]=="plate" and state.stations[counter].item==Menu.key(Menu.I.SALAD_DISH),"real staged salad and held clean plate")
		var plan:=Rules.Cooking.simulate(state,state.stations[counter],"plate")
		check(plan.get("hand","")==Menu.key(Menu.I.SALAD_DISH) and plan.get("item","")=="plate","canonical clean plate swaps with finished salad")
		await present(counter,"交换沙拉","swap")
		use(counter)
		check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH) and state.stations[counter].item=="plate","swap serves actual salad and preserves clean plate on counter")
	await present(table,"上菜","serve" if show else "")
	use(table)
	check(state.hands[0]=="","served real customer")
	await present(-1,"用餐")
	if early_plate:
		use(counter);use(rack)
	var dirty:=dirty_table()
	if dirty<0:return
	await present(dirty,"收脏盘","collect" if show else "")
	use(dirty)
	var sink:=station("sink")
	await present(sink,"放入水槽")
	use(sink)
	await present(sink,"长按交互键清洗","wash" if show else "")
	var stock:int=state.stock
	hold_work(sink,Menu.rules(2).wash_time)
	check(state.stock==stock+1 and state.stations[sink].item=="","actual washed clean plate restored")

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate()
	root.add_child(game)
	game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":1})
	game.set_physics_process(false)
	state=game.rules.s
	await process_frame;await process_frame
	var decor:=station("decor")
	use(decor)
	game.room.draw(state,0)
	var destination:=Map.grid(game.room.opening_destination_guide.position)
	check(aim_cell(destination),"actual suggested empty cell")
	tap(game.controls.touch)
	check(state.tutorial_placed,"actual flower movement")
	var start:Button=game.ui._hud_shop.find_children("*","Button",true,false)[0]
	start.pressed.emit()
	await process_frame
	await present(-1,"等待")
	var first:=customer()
	if first<0:quit(1);return
	await cook_first(first,true,true)
	# After loading a real sink the guide must have pointed to it; once
	# clean, it disappears until the next actionable customer.
	await present(-1,"等待")
	var next_guest:=customer()
	if next_guest<0:quit(1);return
	await cook_first(next_guest,false,false)
	for i in 900:
		if state.phase!="open":break
		game.rules.tick(.1)
	check(state.phase=="summary" and state.served==2,"first day real completion")
	game.screen()
	game.command("advance")
	check(state.phase=="prep" and state.day==2,"actual next day")
	game.room.draw(state,0)
	check(not marker.visible,"no stale guide at next prep")
	game.command("advance")
	await process_frame
	await present(-1,"等待")
	var other:=customer()
	check(other>=0,"day two guest")
	if other>=0:
		await present(other,"点餐","day2")
		game.command("pause")
		game.room.draw(state,0)
		check(not marker.visible,"hidden on pause")
		game.command("pause")
		await process_frame
		await present(other,"点餐")
		# Turn the actual viewport narrower and wider, not only a formula.
		for size in [Vector2i(844,390),Vector2i(1560,720)]:
			root.size=size
			await process_frame;await process_frame
			await present(other,"点餐","narrow" if size.x==844 else "wide")
			check(root.get_visible_rect().has_point(game.room.camera.unproject_position(marker.position+Vector3.UP)),"marker in actual viewport")
	if other>=0:
		# Recover the opposite wrong order on day two: picking up cut
		# lettuce before a plate. Staging and combining are real actions.
		use(other)
		var board:=station("board")
		var counter:=station("counter")
		use(station("lettuce"));use(board)
		hold_work(board,Menu.rules(2).chop_time)
		use(board)
		check(state.hands[0]==Menu.key(Menu.I.CUT_LETTUCE),"actual chopped lettuce taken too early")
		await present(counter,"切好的生菜先放空桌")
		use(counter)
		await present(station("rack"),"取净盘")
		use(station("rack"))
		await present(counter,"装盘")
		use(counter)
		check(state.hands[0]==Menu.key(Menu.I.SALAD_DISH),"actual reverse-route salad")
		await present(other,"上菜")
		use(other)
	var cached:=Opening.step(state)
	for i in 20:game.room.draw(state,0)
	check(is_same(cached,Opening.step(state)),"idle guide result cache reused")
	check(is_same(marker,game.room.opening_service_guide),"marker stays pooled throughout")
	# The shared room is also used outside the first lesson; marker must not
	# appear in the other seven lessons or career.
	for chapter in range(2,9):
		var r:=Rules.new(1,"quick",0,0,0,1,"standard",12,chapter)
		r.advance(Rules.Layout.SPAWNS.slice(0,1))
		check(Opening.step(r.s).is_empty(),"no guide leak lesson "+str(chapter))
	var career:=Rules.new(1,"career")
	career.advance(Rules.Layout.SPAWNS.slice(0,1))
	check(Opening.step(career.s).is_empty(),"no guide leak career")
	print("OPENING TOUCH SERVICE ",checks," checks ",errors," failures")
	game.queue_free();await process_frame
	quit(int(errors>0))
