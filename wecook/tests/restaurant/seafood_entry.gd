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
	game.lan.local_room=true;game.lan.members={1:1,2:2}
	game._district=&"restaurant";game._show_map(false)
	await process_frame
	var stop:=Course.stop_for_chapter(9)
	check(stop==11 and Course.chapter(stop)==9 and District.SHOPS.size()==Course.NAMES.size()+3,"new stable stop and display number")
	check(Course.options(6).mode=="career" and Course.options(7).mode=="practice" and Course.options(8).layout==5,"three prior special stops stable")
	var route=game.page.route
	for i in District.SHOPS.size():check(route.vehicle.clear_at(route.stop(i),15),"parking valid "+str(i))
	# The navigation buttons follow lesson order rather than wire stop IDs.
	game.page.park(Course.stop_for_chapter(8));check(not game.page.get_node("Briefing/Next").disabled,"eight-next enabled");game.page.get_node("Briefing/Next").pressed.emit()
	check(game.page.selected==stop,"course eight next leads to course nine")
	check(not game.page.get_node("Briefing/Next").disabled,"eight-next enabled");game.page.get_node("Briefing/Next").pressed.emit()
	check(game.page.selected==12,"next leads to new chapter ten")
	game.page.get_node("Briefing/Next").pressed.emit()
	check(game.page.selected==6,"next leads to HQ, not duplicate lesson")
	# Actual drive from bottom-row plaza to the appended southern road.
	game.page.park(6)
	for waypoint:Vector3 in [Vector3(-5,0,9),Vector3(-5,0,18),route.stop(stop)]:
		for i in 500:
			var delta:Vector3=waypoint-route.target
			if delta.length()<.24:break
			route.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
		check(route.target.distance_to(waypoint)<.35,"actual van reached "+str(waypoint))
	game.page.park(stop);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview.restaurant_preview!=null and game.page.get_node("Briefing/Name").text.begins_with("09"),"new preview and displayed nine")
	await capture(dir,"map")
	game._visit(stop);await process_frame
	check(game.page.has_meta("restaurant"),"actual restaurant visit")
	var r=game.page.get_child(0)
	check(r.ui.tutorial_chapter==9 and r.stop==stop,"actual entry selects chapter9")
	await capture(dir,"menu")
	r.command("quick")
	await process_frame
	check(r.rules.s.chapter==9 and r.rules.s.family==4 and r.rules.s.layout==8 and r.rules.s.limit==4,"start actual nine")
	r.command("advance");check(r.rules.s.phase=="open","opening day")
	r.leave_restaurant()
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==stop,"return to same new parking")
	print("SEAFOOD ENTRY ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
