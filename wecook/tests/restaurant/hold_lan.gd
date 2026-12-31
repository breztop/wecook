extends SceneTree
const Game:=preload("res://game/game.gd")
const Map:=preload("res://modes/restaurant/levels/corner.gd")
const Course:=preload("res://modes/restaurant/data/tutorial_course.gd")
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:failures+=1;push_error(why)
func wait_for(ok:Callable,seconds:float)->bool:
	var start:=Time.get_ticks_msec()
	while not ok.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return ok.call()
func held(down: bool)->void:
	var event:=InputEventKey.new()
	event.keycode=KEY_E
	event.physical_keycode=KEY_E
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="host"
	var chapter:=1
	var stop:=Course.stop_for_chapter(chapter)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if not host:await create_timer(.8).timeout
	game._open_lobby("",false,false)
	game.page.set_online(false)
	game.page.port.text=args[1]
	if host:game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	if not await wait_for(func():return game.lan.on_map and game.lan.active and game.lan.guest!=0,12):
		check(false,"connected");quit(1);return
	if host:check(game.lan.switch_mode(&"restaurant"),"switch restaurant")
	if not await wait_for(func():return game.lan.mode_id==&"restaurant" and game.page is Game.MapPage and game.page.district==&"restaurant" and not game._flying and not game._preparing,15):
		check(false,"restaurant map");quit(1);return
	if host:
		game.page.park(stop);game._visit(stop)
	if not await wait_for(func():return game.page.has_meta("restaurant") and game.page.get_child_count()>0,10):
		check(false,"actual course entry");quit(1);return
	var r=game.page.get_child(0)
	if not await wait_for(func():return r.playing and r.link.playing,10):
		check(false,"both restaurant peers started");quit(1);return
	check(r.stop==stop and r.rules.s.chapter==chapter and r.rules.s.layout==chapter-1 and r.rules.s.players==2,"same canonical chapter")
	if chapter==2:check(Course.hint(r.rules.s).contains("双人"),"real two-seat prep advice")
	if host:r.command("advance")
	check(await wait_for(func():return r.rules.s.phase=="open",8),"actual open state both peers")
	var state:Dictionary=r.rules.s
	var board:int=state.stations.find_custom(func(m):return m.kind=="board")
	check(board>=0,"board exists")
	if host:
		state.stations[board].item="lettuce"
		r.rules.kitchen.rebuild_slots(state)
		r.dirty=true
		var cell:Vector2i=state.stations[board].cell
		var occupied:=Map.occupied(state.stations)
		for d in Map.DIRECTIONS:
			if Map.BOUNDS.has_point(cell+d) and not occupied.has(cell+d):
				r.room.chefs[1].position=Map.world(cell+d)
				r.room.chefs[1].face(Vector3(-d.x,0,-d.y))
				if r.room.can_reach(1,board,state):
					r.motion_players[1].reset(state.round)
					break
	check(await wait_for(func():return r.rules.s.stations[board].item=="lettuce" and r.room.can_reach(1,board,r.rules.s),5),"authoritative loaded board and replicated pose")
	if host:
		check(await wait_for(func():return r.rules.workers[1]==board and r.rules.s.stations[board].time>.2,10),"guest actual keyboard holds authoritative board")
		check(await wait_for(func():return r.rules.workers[1]<0,10),"guest release reaches authority")
		var progress:float=r.rules.s.stations[board].time
		await create_timer(.4).timeout
		check(is_equal_approx(r.rules.s.stations[board].time,progress),"released board cannot continue")
		r.leave_restaurant()
	else:
		await create_timer(.8).timeout
		check(r.room.aim(1,r.rules.s).id==board,"guest actual focused board")
		held(true)
		check(await wait_for(func():return r.rules.s.stations[board].time>.2,8),"guest observes real network progress")
		held(false)
	check(await wait_for(func():return game.page is Game.MapPage and game.page.district==&"restaurant",12),"return to map")
	print("RESTAURANT HOLD LAN ",args[0],": ",failures," failures")
	await create_timer(.6).timeout
	game.queue_free();await process_frame;quit(int(failures>0))
