extends SceneTree
## Formal starter entry via actual map/restaurant mouse buttons, keyboard
## actions and shared touch controls. Adjacent poses isolate input targeting;
## continuous cooperative walking is separately tested by real LAN.
const Game:=preload("res://game/game.gd")
const Rules:=preload("res://modes/restaurant/rules/restaurant.gd")
const Map:=Rules.Map
const Menu:=Rules.Menu
var failures:=0
var checks:=0
var r
var s:Dictionary
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func click(control:Control):
	check(is_instance_valid(control) and control.is_visible_in_tree(),"actual mouse button visible")
	var at:=control.get_global_rect().get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=at
		root.push_input(event,true)
func key(code:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.pressed=down
		root.push_input(event,true)
func touch(point:Vector2,down:bool,id:=4):
	var event:=InputEventScreenTouch.new()
	event.position=point;event.index=id;event.pressed=down
	root.push_input(event,true)
func button(token:String)->Button:
	for node in r.ui.root.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and node.text.contains(token):return node
	check(false,"actual button "+token);return null
func station(kind:String)->int:
	for i in s.stations.size():
		if s.stations[i].kind==kind:return i
	check(false,"station "+kind);return -1
func aim(cell:Vector2i,id:=-1)->bool:
	var taken:=Map.occupied(s.stations)
	var routes:=Map.routes(s.stations)
	for d in Map.DIRECTIONS:
		var at:Vector2i=cell+d
		if not Map.BOUNDS.has_point(at) or taken.has(at) or not routes.has(at):continue
		var chef=r.room.chefs[0]
		chef.position=Map.world(at);chef.face(Vector3(-d.x,0,-d.y))
		var target:Dictionary=r.room.aim(0,s)
		if (id<0 and target.cell==cell) or target.id==id:return true
	return false
func use(id:int,keyboard:=false):
	check(aim(s.stations[id].cell,id),"legal actual interaction target")
	if keyboard:key(KEY_E)
	else:
		var at:Vector2=r.controls.touch.buttons[&"use_station"]
		touch(at,true);touch(at,false)
func work(id:int,time:float):
	check(aim(s.stations[id].cell,id),"actual work aim")
	var at:Vector2=r.controls.touch.buttons[&"work"]
	touch(at,true,5)
	check(r.controls.work(0),"actual held work touch")
	for i in ceili((time+.06)/.05):
		r.drive(0,Vector2.ZERO,r.controls.work(0),.05);r.rules.tick(.05)
	touch(at,false,5);r.drive(0,Vector2.ZERO,false,.05)
	check(not r.controls.work(0),"actual released work")
func capture(dir:String,name:String):
	if dir.is_empty():return
	r.room.draw(s,0);r.ui.update(s,r.contexts())
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual frame")
func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	var out:=args[0] if not args.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);await process_frame;await process_frame
	game.lan.local_room=true;game.lan.members={1:1}
	game._district=&"restaurant";game._show_map(false)
	await process_frame;await process_frame
	check(game.page.selected==0 and game.page.get_node("Briefing/Name").text.begins_with("01"),"actual starter parked")
	click(game.page.get_node("Briefing/CoOp"))
	await process_frame;await process_frame
	check(game.page.has_meta("restaurant"),"actual mouse enters restaurant")
	if not game.page.has_meta("restaurant"):game.queue_free();await process_frame;quit(1);return
	r=game.page.get_child(0);r.ui.touch_enabled=true
	check(r.stop==0 and r.ui.tutorial_chapter==1,"actual starter menu")
	click(button("开始营业"));await process_frame;await process_frame
	check(r.playing and r.rules.s.phase=="prep","actual mouse starts starter preparation")
	if not r.playing:game.queue_free();await process_frame;quit(1);return
	r.set_physics_process(false);s=r.rules.s
	check(s.chapter==1 and s.players==1 and is_instance_valid(r.controls.touch),"actual shared touch pad")
	var decor:=station("decor")
	use(decor,true);check(s.moving[0]==decor,"keyboard E picks up decoration")
	r.room.draw(s,0)
	var dst:=Map.grid(r.room.opening_destination_guide.position)
	check(aim(dst),"actual legal highlighted placement")
	key(KEY_E)
	check(s.tutorial_placed and s.moving[0]==-1,"keyboard E places decor")
	await capture(out,"keyboard_decoration")
	var focus:=root.gui_get_focus_owner()
	if focus:focus.release_focus()
	key(KEY_ENTER);await process_frame
	check(s.phase=="open" and s.total==2,"keyboard Enter opens actual day")
	for i in 500:
		r.rules.tick(.1)
		if s.guests.any(func(g):return g.state=="order"):break
	var waits:Array=s.guests.filter(func(g):return g.state=="order")
	check(not waits.is_empty(),"actual seated guest")
	if waits.is_empty():game.queue_free();await process_frame;quit(1);return
	var table:int=waits[0].table
	use(table,true);check(s.guests[0].state=="wait","keyboard E takes order")
	use(station("lettuce"));check(s.hands[0]=="lettuce","touch takes lettuce")
	var board:=station("board");use(board);work(board,Menu.rules(2).chop_time)
	check(s.stations[board].item==Menu.key(Menu.I.CUT_LETTUCE),"touch chops actual lettuce")
	use(station("rack"));use(board)
	check(s.hands[0]==Menu.key(Menu.I.SALAD_DISH),"touch plates shared salad")
	await capture(out,"touch_salad")
	use(table,true)
	for i in 250:
		r.rules.tick(.1)
		if s.stations[table].item=="dirty":break
	check(s.served==1 and s.stations[table].item=="dirty","keyboard served first real customer")
	use(table);use(station("sink"));work(station("sink"),Menu.rules(2).wash_time)
	check(s.stock==4 and s.hands[0]=="","touch actual washed plate")
	key(KEY_ESCAPE);await process_frame
	check(s.paused,"keyboard Escape pauses")
	click(button("返回地图"));await process_frame;await process_frame
	check(game.page is Game.MapPage and game.page.selected==0,"actual mouse returns to starter parking")
	print("OPENING INPUT ENTRY ",checks," checks ",failures," failures; served=1 washed=1")
	game.queue_free();await process_frame;await create_timer(.25).timeout;await process_frame
	quit(int(failures>0))
