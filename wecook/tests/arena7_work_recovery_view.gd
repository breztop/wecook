extends "res://tests/arena7_seafood_view.gd"
const Presenter:=preload("res://ui/kitchen_presenter.gd")
func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	if is_instance_valid(local) and local.phase==local.Phase.PLAYING:
		for side in 2:
			var hud=local.huds[side];var panel:Control=hud.bottom.get_node("Feedback")
			if panel.visible:check(not panel.get_global_rect().intersects(hud.players[0].get_global_rect()),"postdraw hand/feedback clear")
	print("SEAFOOD WORK RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func button(side:int,id:StringName,title:String)->void:
	check(kitchen.state.can_use(1,id) and kitchen.state.touch_action_label(1,id)==title,"real canonical seafood action "+title)
	if local.pads.is_empty():return
	touch_usable(side,id)
	var pad:Control=local.pads[side]
	check(pad._button_title(&"use_station")==tr(title),"actual visible seafood button "+title)
	check(pad.get_theme_default_font().get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"real title fits")
	for c in tr(title):check(pad.get_theme_default_font().has_char(c.unicode_at(0)),"button glyph "+c)
func rinse(crab:bool)->void:
	use_connected(&"catch_crab" if crab else &"catch_lobster",1)
	use_connected(&"rinse",1)
	use_connected(&"rinse",1,State.RINSE_TIME)
	use_connected(&"rinse",1)
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("en" if "--english" in args else "zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if "--english" in args:
		TranslationServer.set_locale("en")
		check(TranslationServer.get_locale().begins_with("en") and tr("Hold to rinse")=="Hold to rinse","actual English locale after preference load")
	game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(6);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[6],"formal seventh flag")
	game.page.preview.render_now();await picture(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"real independent split")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for side in 2:
		reset_room(local.kitchens[side])
		var first:=&"steam" if side==0 else &"steam_2"
		var second:=&"steam_2" if side==0 else &"steam"
		var pics:=dir if side==0 else ""
		var basin:State.Slot=kitchen.state.slots[&"rinse"]
		var board:State.Slot=kitchen.state.slots[&"prep"]
		use_connected(&"catch_crab",1);use_connected(&"rinse",1)
		check(basin.item==Item.DIRTY_CRAB and kitchen.state.resolve_hand(1,&"rinse")==State.HandAction.HOLD,"real mandatory hold established")
		cue(side,tr("Hold to rinse"));button(side,&"rinse","Rinse now");await picture(pics,"rinse")
		kitchen.advance_work(State.RINSE_TIME+1.0,{})
		check(basin.item==Item.DIRTY_CRAB and is_zero_approx(basin.timer),"waiting without Hold cannot rinse")
		use_connected(&"rinse",1,1.0);var partial:float=basin.timer
		kitchen.advance_work(1.0,{})
		check(basin.item==Item.DIRTY_CRAB and is_equal_approx(basin.timer,partial),"actual pause preserves progress")
		cue(side,tr("Hold to rinse"));button(side,&"rinse","Rinse now");await picture(pics,"partial_rinse")
		use_connected(&"rinse",1,State.RINSE_TIME-partial)
		cue(side,tr("Take rinsed seafood"));use_connected(&"rinse",1)
		check(kitchen.state.held_item(1)==Item.CRAB and basin.item==Item.EMPTY,"same physically rinsed crab")
		use_connected(&"prep",1,1.0);check(board.item==Item.CRAB and board.timer>0.0,"partially chopped crab")
		cue(side,tr("Finish chopping crab"));touch_usable(side,&"prep");await picture(pics,"board_work")
		# A second real crab is ready while the sole board holds the first.
		rinse(true)
		check(kitchen.state.held_item(1)==Item.CRAB and not kitchen.state.can_use(1,&"prep") and kitchen.state.resolve_hand(1,&"bench")==State.HandAction.SURFACE_PLACE,"occupied board, legal crab staging")
		cue(side,tr("Board occupied · stage crab"));touch_usable(side,&"bench");await picture(pics,"board_busy")
		use_connected(&"bench",1)
		cue(side,tr("Finish chopping crab"))
		use_connected(&"prep",1,kitchen.state.rules.chop_time)
		check(board.item==Item.CUT_CRAB and kitchen.state.slots[&"bench"].item==Item.CRAB,"actual first chopped, second staged")
		cue(side,tr("Take chopped crab"));touch_usable(side,&"prep");await picture(pics,"board_ready")
		use_connected(&"prep",1);check(kitchen.state.held_item(1)==Item.CUT_CRAB,"actual same board product acquired")
		button(side,first,"Steam now");await picture(pics,"steam_load")
		use_connected(first,1)
		# Next lobster has a genuine open ticket; no extra raw catch.
		kitchen.advance_work(maxf(0,24.01-kitchen.state.elapsed),{})
		rinse(false);button(side,second,"Steam now");use_connected(second,1)
		wait_hot(second)
		check(kitchen.state.slots[first].item==Item.HOT_STEAMED_CRAB,"actual two hot steamers available")
		use_connected(&"plates",1);button(side,first,"Plate");await picture(pics,"plate")
		use_connected(first,1);use_connected(&"bench_3",1);use_connected(&"plates",1)
		check(kitchen.state.resolve_hand(1,&"bench_3")==State.HandAction.PLATE_SWAP,"actual staged crab swap")
		button(side,&"bench_3","Swap");await picture(pics,"swap")
		use_connected(&"bench_3",1);use_connected(&"hatch",1)
		use_connected(&"bench_3",1);button(side,second,"Plate");use_connected(second,1);use_connected(&"hatch",1)
		check(kitchen.state.served==2 and kitchen.state.score==280 and kitchen.state.awaiting_pickup==2,"real two dishes 280")
		use_connected(&"returns",1);use_connected(&"sink",1);use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
		check(kitchen.state.plates_washed==2 and kitchen.state.clean_plates==3,"two true washes")
		use_connected(&"drain",1);use_connected(&"plates",1)
		check(kitchen.state.slots[&"bench"].item==Item.CRAB and kitchen.state.clean_plates==3,"actual remaining safe crab, all plates")
		kitchen.advance_work(maxf(0,48.01-kitchen.state.elapsed),{})
		cue(side,tr("Take staged seafood"));await picture(pics,"staged")
		use_connected(&"bench",1);use_connected(&"prep",1,kitchen.state.rules.chop_time);use_connected(&"prep",1)
		use_connected(first,1);wait_hot(first);use_connected(&"plates",1);use_connected(first,1);use_connected(&"hatch",1)
		check(kitchen.state.served==3 and kitchen.state.score==430 and kitchen.state.clean_plates==2,"real same staged crab third dish")
		if side==0:check(local.kitchens[1].state.served==0,"opponent independent")
	var presenter:=Presenter.new();var start:=Time.get_ticks_usec()
	for i in 5000:presenter.race_seafood_status(kitchen.state,1)
	print("SEAFOOD WORK HUD 5000 usec ",Time.get_ticks_usec()-start," static MiB ",OS.get_static_memory_usage()/1048576.0)
	await picture(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"real tied results")
	local.restart();check(local.kitchens[0].state.clean_plates==3 and local.kitchens[1].state.served==0,"actual clean rematch")
	print("SEAFOOD WORK ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
