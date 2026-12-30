extends SceneTree
const Game:=preload("res://game/game.gd")
const District:=preload("res://ui/district.gd")
const Course:=District.Tutorial
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func capture(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual scene")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);await process_frame
	game.lan.local_room=true;game.lan.members={1:1}
	game._district=&"restaurant";game._show_map(false)
	await process_frame
	var stop:=Course.stop_for_chapter(1)
	check(stop==0 and Course.ordered_stops()==[0,1,2,3,4,5,9,10,11,12,6,7,8],"ten actual lessons preserve management stops")
	check(Course.options(6).mode=="career" and Course.options(7).mode=="practice" and Course.options(8).layout==5,"management entries unchanged")
	game.page.park(stop);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview.restaurant_preview!=null and game.page.get_node("Briefing/Name").text.begins_with("01"),"actual starter preview")
	await capture(dir,"map")
	game._visit(stop);await process_frame
	check(game.page.has_meta("restaurant"),"actual restaurant visit")
	var r=game.page.get_child(0)
	check(r.ui.tutorial_chapter==1 and r.stop==stop,"actual entry selects chapter1")
	await capture(dir,"menu")
	r.command("quick")
	await process_frame
	check(r.rules.s.chapter==1 and r.rules.s.family==2 and r.rules.s.layout==0 and r.rules.s.limit==3,"start actual beginner")
	check(Course.hint(r.rules.s).contains("花艺"),"beginner furniture exercise still first")
	# Opening remains available if a player skips the optional exercise.
	r.command("advance")
	check(r.rules.s.phase=="open" and r.rules.s.total==2,"actual two-customer day")
	r.leave_restaurant();await process_frame
	check(game.page is Game.MapPage and game.page.selected==stop,"return same parking")
	print("OPENING ENTRY ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
