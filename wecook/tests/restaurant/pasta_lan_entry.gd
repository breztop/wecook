extends SceneTree
const Game:=preload("res://game/game.gd")
const Course:=preload("res://modes/restaurant/data/tutorial_course.gd")
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:failures+=1;push_error(why)
func wait_for(ok:Callable,seconds:float)->bool:
	var start:=Time.get_ticks_msec()
	while not ok.call() and Time.get_ticks_msec()-start<seconds*1000:await process_frame
	return ok.call()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="host"
	var chapter:=int(args[2]) if args.size()>2 else 7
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
	if host:
		await create_timer(.6).timeout
		r.leave_restaurant()
	check(await wait_for(func():return game.page is Game.MapPage and game.page.district==&"restaurant",10),"return to map")
	if host:check(game.page.selected==stop,"same course parking")
	print("RESTAURANT ",chapter," LAN ",args[0],": ",failures," failures")
	await create_timer(.6).timeout
	game.queue_free();await process_frame;quit(int(failures>0))
