extends SceneTree
const Game = preload("res://game/game.gd")
const Restaurant = preload("res://modes/restaurant/game/game.tscn")
const SharedPad = preload("res://ui/touch_pad.gd")
var checks := 0
var failures := 0
var capture_dir := ""
func _initialize(): run.call_deferred()
func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func capture(label: String):
	await process_frame
	await process_frame
	if not capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		var path := capture_dir.path_join(label + ".png")
		var image := root.get_texture().get_image()
		check(image.save_png(path) == OK, "capture: " + label)
func geometry(label: String, nodes: Array):
	for node in nodes:
		if not is_instance_valid(node): continue
		print("RECT ",label," ", node.name, " ", node.get_global_rect(), " ", node.visible)
func restaurant_geometry(game):
	var ui = game.ui
	var safe: Rect2 = preload("res://ui/screen_layout.gd").safe_rect(ui.root)
	var pad = game.controls.touch
	var cards: Array = ui.gameplay.players
	var left: Control = ui._hud_shop
	var right: Control = ui._hud_right
	geometry("restaurant", [left,right,ui._edit_controls,ui.gameplay.bottom]+cards)
	if is_instance_valid(left):
		check(safe.grow(1).encloses(left.get_global_rect()),"shop fully inside safe area")
		check(not left.get_global_rect().intersects(right.get_global_rect()),"side panels clear")
		check(not left.get_global_rect().intersects(pad.stick.get_global_rect()),"shop clears actual joystick")
	check(safe.grow(1).encloses(right.get_global_rect()),"right fully inside safe area")
	check(right.get_global_rect().end.y<=pad.buttons[&"use_station"].y - 54,"right clear of Use")
	for card in cards:
		check(safe.grow(1).encloses(card.get_global_rect()), "status inside safe area")
		if is_instance_valid(left):check(not card.get_global_rect().intersects(left.get_global_rect()),"status clear of shop")
		check(not card.get_global_rect().intersects(right.get_global_rect()),"status clear of right panel")
	check(pad is SharedPad, "shared touch pad")
func run():
	var args := Array(OS.get_cmdline_user_args()).filter(func(a):return not a.begins_with("--"))
	capture_dir = args[0] if not args.is_empty() else ""
	root.size = Vector2i(844,390)
	TranslationServer.set_locale("zh_CN")
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	game._show_map()
	game._select_level(0)
	game._start_shift(true)
	game.kitchen.set_physics_process(false)
	game._refresh_hud()
	await process_frame
	geometry("coop", game.hud.players + game.hud.cards + [game.hud.top.get_node("Pause")])
	check(game.hud.players.size()==2,"cooperative slots")
	var before_paint: int = game.hud.players[0].paint_revision
	for i in 20: game._refresh_hud()
	check(game.hud.players[0].paint_revision==before_paint,"cooperative skips identical player-card repaint")
	await capture("cooperative")
	game._show_scores()
	await process_frame
	check(game.page==game.score_panel and is_instance_valid(game.score_panel.live),"actual score panel uses shared widgets")
	await capture("cooperative_scores")
	game.score_panel.closed.emit()
	game._pause()
	await process_frame
	check(game.page is Game.PauseMenu and game.page.get_node("Backdrop").mouse_filter==Control.MOUSE_FILTER_STOP,"actual pause uses shared modal shade")
	await capture("cooperative_pause")
	game._resume()
	game._show_result()
	await process_frame
	check(game.page is Game.ShiftResult and game.page.heading!=null and game.page.details!=null,"actual shift result uses inherited frame")
	check(game.page.get_node("Dialog/Primary").pressed.get_connections().size()>0,"shift result action wired")
	await capture("cooperative_result")
	game._show_home()
	game._district=&"arena";game._show_map(false)
	await process_frame
	game.page.park(4)
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	check(is_instance_valid(local),"actual arena entry")
	if is_instance_valid(local):
		local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
		local._update_hud()
		await process_frame
		geometry("arena",local.huds[0].players)
		await capture("arena")
	game.queue_free()
	await process_frame
	var dining=Restaurant.instantiate()
	root.add_child(dining)
	dining.ui.touch_enabled=true
	dining.set_physics_process(false)
	dining.command("practice")
	await process_frame
	await process_frame
	check(dining.rules.s.phase=="prep","restaurant real prep")
	dining.ui.update(dining.rules.s,dining.contexts())
	check(not dining.ui.stats.text.is_empty(),"restaurant prep HUD populated")
	var undo=false
	var redo=false
	for button in dining.ui._edit_controls.find_children("*","Button",true,false):
		undo=undo or button.text in ["撤销","Undo"]
		redo=redo or button.text in ["重做","Redo"]
	check(undo and redo,"host prep retains Undo/Redo")
	check(not dining.ui._edit_controls.get_global_rect().intersects(dining.ui._hud_shop.get_global_rect()),"Undo/Redo separate from shop")
	check(not dining.ui._edit_controls.get_global_rect().intersects(dining.controls.touch.stick.get_global_rect()),"Undo/Redo clear joystick")
	restaurant_geometry(dining)
	await capture("restaurant_prep")
	dining.command("advance")
	await process_frame
	await process_frame
	check(dining.rules.s.phase=="open","restaurant real service")
	dining.ui.update(dining.rules.s,dining.contexts())
	check(not dining.ui.queue_summary.text.is_empty(),"restaurant queue HUD populated")
	restaurant_geometry(dining)
	await capture("restaurant_service")
	dining.command("pause")
	await process_frame
	check(dining.ui.pause_page.scene_file_path=="res://ui/pause_menu.tscn","actual same pause overlay")
	await capture("restaurant_pause")
	dining.queue_free()
	await process_frame
	var practice := load("res://ui/practice_result.tscn").instantiate() as Control
	root.add_child(practice)
	await process_frame
	var actions_seen: Array[String] = []
	practice.start_requested.connect(func():actions_seen.append("start"))
	practice.home_requested.connect(func():actions_seen.append("home"))
	practice.get_node("Dialog/Primary").pressed.emit()
	practice.get_node("Dialog/Secondary").pressed.emit()
	check(actions_seen==["start","home"],"practice inherited result actions preserved")
	check(practice.get_node("Dialog/Heading").text=="Practice complete","practice heading preserved")
	check(practice.get_node("Dialog").size==Vector2(650,346),"identical shared result dimensions")
	practice.queue_free()
	await process_frame
	print("HUD FRAMEWORK GEOMETRY: ",checks," checks ",failures," failures")
	quit(int(failures!=0))
