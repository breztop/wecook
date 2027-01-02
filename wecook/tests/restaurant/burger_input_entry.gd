extends "res://tests/restaurant/opening_input_entry.gd"
## Real formal mouse navigation from lesson one to four, mixed keyboard and
## touch controls. Shared input primitives are inherited from the starter.
func capture_root(dir:String,name:String):
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual entry frame")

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
	check(game.page.selected==0,"actual starter initial parking")
	click(game.page.get_node("Briefing/Next"))
	await process_frame;await process_frame
	click(game.page.get_node("Briefing/Next"))
	await process_frame;await process_frame
	click(game.page.get_node("Briefing/Next"))
	await process_frame;await process_frame
	check(game.page.selected==3 and game.page.get_node("Briefing/Name").text.begins_with("04"),"actual mouse next selects lesson 4")
	await capture_root(out,"map")
	click(game.page.get_node("Briefing/CoOp"))
	await process_frame;await process_frame
	check(game.page.has_meta("restaurant"),"actual mouse enters restaurant")
	if not game.page.has_meta("restaurant"):game.queue_free();await process_frame;quit(1);return
	r=game.page.get_child(0);r.ui.touch_enabled=true
	check(r.stop==3 and r.ui.tutorial_chapter==4,"actual lesson 4 menu")
	await capture_root(out,"menu")
	click(button("开始营业"));await process_frame;await process_frame
	check(r.playing and r.rules.s.phase=="prep","actual mouse starts burger preparation")
	if not r.playing:game.queue_free();await process_frame;quit(1);return
	r.set_physics_process(false);s=r.rules.s
	check(s.chapter==4 and s.players==1 and is_instance_valid(r.controls.touch),"actual shared touch pad")
	var decor:=station("decor")
	use(decor,true);check(s.moving[0]==decor,"keyboard E picks up decoration")
	var origin:Vector2i=s.stations[decor].cell
	var legal:=false
	for d in Map.DIRECTIONS:
		var candidate:Vector2i=origin+d
		if r.room.placement_state(0,s,candidate)==r.room.Placement.READY and aim(candidate):
			legal=true;break
	check(legal,"actual legal alternative placement")
	key(KEY_E)
	check(s.tutorial_placed and s.moving[0]==-1,"keyboard E places decor")
	await capture(out,"keyboard_decoration")
	var focus:=root.gui_get_focus_owner()
	if focus:focus.release_focus()
	key(KEY_ENTER);await process_frame
	check(s.phase=="open" and s.total==4,"keyboard Enter opens actual day")
	for i in 500:
		r.rules.tick(.1)
		if s.guests.any(func(g):return g.state=="order"):break
	var waits:Array=s.guests.filter(func(g):return g.state=="order")
	check(not waits.is_empty(),"actual seated guest")
	if waits.is_empty():game.queue_free();await process_frame;quit(1);return
	var table:int=waits[0].table
	use(table,true);check(s.guests[0].state=="wait","keyboard E takes order")
	use(station("raw"));check(s.hands[0]==Menu.key(Menu.I.BEEF),"touch takes beef")
	var board:=station("board");use(board);work(board,Menu.rules(0).chop_time)
	check(s.stations[board].item==Menu.key(Menu.I.CUT_BEEF),"touch chops actual beef")
	use(board);var grill:=station("grill");use(grill);use(station("rack"))
	for i in ceili((Menu.rules(0).cook_time+.1)/.1):r.rules.tick(.1)
	check(s.stations[grill].item==Menu.key(Menu.I.HOT_BEEF),"actual timed grill ready")
	use(grill);use(station("bun"))
	check(s.hands[0]=="burger","touch assembles shared burger")
	await capture(out,"touch_burger")
	use(table,true)
	for i in 250:
		r.rules.tick(.1)
		if s.stations[table].item=="dirty":break
	check(s.served==1 and s.stations[table].item=="dirty","keyboard served first real customer")
	use(table);use(station("sink"));work(station("sink"),Menu.rules(0).wash_time)
	check(s.stock==4 and s.hands[0]=="","touch actual washed plate")
	key(KEY_ESCAPE);await process_frame
	check(s.paused,"keyboard Escape pauses")
	click(r.ui.pause_page.get_node_or_null("Dialog/Map") if is_instance_valid(r.ui.pause_page) else null);await process_frame;await process_frame
	check(game.page is Game.MapPage and game.page.selected==3,"actual mouse returns to lesson 4 parking")
	print("BURGER INPUT ENTRY ",checks," checks ",failures," failures; served=1 washed=1")
	game.queue_free();await process_frame;await create_timer(.25).timeout;await process_frame
	quit(int(failures>0))
