extends SceneTree
## One formal menu/map/restaurant lifecycle for every authored teaching lesson.
const Game := preload("res://game/game.gd")
const District := preload("res://ui/district.gd")
const Course := District.Tutorial
# Independent expected data: stable stop, family, days, seats, day-one guests, prep hint.
# Append one row when formally adding a chapter; do not derive expected IDs from runtime.
const CASES := [
	[0, 2, 3, 1, 2, "花艺"], [1, 2, 3, 2, 3, "双人"],
	[2, 8, 3, 2, 3, "土豆"], [3, 0, 3, 2, 4, "牛肉"],
	[4, 5, 3, 2, 4, "鱼"], [5, 3, 5, 2, 4, "披萨"],
	[9, 7, 4, 2, 4, ""], [10, 10, 4, 2, 3, ""],
	[11, 4, 4, 2, 4, ""], [12, 1, 4, 2, 4, ""],
]
var failures := 0
var checks := 0
func _initialize(): run.call_deferred()
func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(why)
func capture(dir: String, name: String) -> void:
	if dir.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK, "actual scene "+name)
func run() -> void:
	var chosen := 0
	var dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chapter="): chosen = int(arg.get_slice("=",1))
		elif arg.begins_with("--capture="): dir = arg.get_slice("=",1)
	TranslationServer.set_locale("zh_CN")
	var ordered: Array = CASES.map(func(row):return row[0])
	ordered.append_array([6,7,8])
	check(Course.NAMES.size()==CASES.size() and Course.ordered_stops()==ordered, "all teaching and management stops in correct order")
	check(Course.options(6).mode=="career" and Course.options(7).mode=="practice" and Course.options(8).layout==5, "three management entries stable")
	check(District.SHOPS.size()==CASES.size()+3, "one stop per lesson and management entry")
	if chosen < 0 or chosen > CASES.size(): check(false, "valid --chapter=N"); quit(1); return
	for chapter in range(1, CASES.size()+1):
		if chosen != 0 and chosen != chapter: continue
		await visit(chapter, dir)
	print("COURSE ENTRY ",checks," checks ",failures," failures")
	quit(int(failures>0))
func visit(chapter:int, dir:String)->void:
	var row:Array=CASES[chapter-1]
	var stop:int=row[0]
	var initial_checks:=checks
	var initial_failures:=failures
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);await process_frame
	game.lan.local_room=true;game.lan.members={1:1} if row[3]==1 else {1:1,2:2}
	game._district=&"restaurant";game._show_map(false)
	await process_frame
	check(Course.stop_for_chapter(chapter)==stop and Course.chapter(stop)==chapter, "stable identity chapter %d"%chapter)
	var route=game.page.route
	if chapter>=7:
		for i in District.SHOPS.size():check(route.vehicle.clear_at(route.stop(i),15),"parking valid "+str(i))
	if chapter>1:
		game.page.park(CASES[chapter-2][0])
		check(not game.page.get_node("Briefing/Next").disabled,"previous next enabled")
		game.page.get_node("Briefing/Next").pressed.emit()
		check(game.page.selected==stop,"previous leads to actual chapter %d"%chapter)
	if chapter>=7:
		game.page.park(stop)
		check(not game.page.get_node("Briefing/Next").disabled,"next enabled")
		game.page.get_node("Briefing/Next").pressed.emit()
		check(game.page.selected==(CASES[chapter][0] if chapter<CASES.size() else 6),"next lesson or HQ")
		if chapter==9 and CASES.size()==10:
			game.page.get_node("Briefing/Next").pressed.emit()
			check(game.page.selected==6,"chapter ten then HQ")
		game.page.park(6)
		var waypoints:Array=[Vector3(-5,0,9),Vector3(-5,0,18)]
		if chapter>=10: waypoints.append(Vector3(-5,0,27))
		waypoints.append(route.stop(stop))
		for waypoint:Vector3 in waypoints:
			for i in 500:
				var delta:Vector3=waypoint-route.target
				if delta.length()<.24:break
				route.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
			check(route.target.distance_to(waypoint)<.35,"actual van reached "+str(waypoint))
	game.page.park(stop);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview.restaurant_preview!=null and game.page.get_node("Briefing/Name").text.begins_with("%02d"%chapter),"actual preview "+str(chapter))
	await capture(dir,"%02d_map"%chapter)
	game._visit(stop);await process_frame
	check(game.page.has_meta("restaurant"),"actual restaurant visit")
	var r=game.page.get_child(0)
	check(r.ui.tutorial_chapter==chapter and r.stop==stop,"actual entry identity")
	await capture(dir,"%02d_menu"%chapter)
	r.command("quick");await process_frame
	check(r.rules.s.chapter==chapter and r.rules.s.family==row[1] and r.rules.s.layout==chapter-1 and r.rules.s.limit==row[2] and r.rules.s.players==row[3],"start actual configured lesson")
	if not row[5].is_empty():check(Course.hint(r.rules.s).contains(row[5]),"actual prep hint")
	r.command("advance")
	check(r.rules.s.phase=="open" and r.rules.s.total==row[4],"actual first opening day (optional exercises not blockers)")
	r.leave_restaurant();await process_frame
	check(game.page is Game.MapPage and game.page.selected==stop,"return same parking")
	print("CHAPTER ",chapter," ",checks-initial_checks," checks ",failures-initial_failures," failures")
	game.queue_free();await process_frame
