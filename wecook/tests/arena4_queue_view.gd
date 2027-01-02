extends "res://tests/arena4_timer_view.gd"
const Presenter:=preload("res://ui/kitchen_presenter.gd")
func frame_geometry(side:int)->void:
	var hud=local.huds[side]
	var feedback:Control=hud.bottom.get_node("Feedback")
	var held:Control=hud.players[0]
	if feedback.visible:
		check(not feedback.get_global_rect().intersects(held.get_global_rect()),"actual reframe preserves hand/feedback separation before HUD refresh")
func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	if is_instance_valid(local) and local.phase==local.Phase.PLAYING:
		for side in 2:
			frame_geometry(side)
			status(local,side,tr("N fryer"))
	print("FRY QUEUE RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func touch_label(side:int,id:StringName,title:String)->void:
	check(kitchen.state.touch_action_label(1,id)==title,"canonical shared button label "+title)
	if local.pads.is_empty():return
	touch_usable(side,id)
	check(local.pads[side]._button_title(&"use_station")==tr(title),"actual visible localized use button "+title)
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(844,390) if "--phone" in args else Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(3);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[3],"real fourth arena flag")
	game.page.preview.render_now();await picture(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual two separate kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	load_batch(&"potato",&"prep",&"fryer")
	load_batch(&"chicken",&"prep_2",&"fryer_2")
	chop(&"potato",&"prep",1)
	check(kitchen.state.held_item(1)==Item.CUT_POTATO and not kitchen.state.can_use(1,&"fryer") and not kitchen.state.can_use(1,&"fryer_2") and kitchen.state.resolve_hand(1,&"lesson_bench")==State.HandAction.SURFACE_PLACE,"both real fryers busy; legal safe countertop")
	status(local,0,tr("Both fryers busy · stage chopped food"));touch_usable(0,&"lesson_bench")
	# Viewport resize uses this production deferred callback. Do not
	# conceal a one-frame overlap by refreshing the HUD before asserting.
	local._frame_side(0);frame_geometry(0);local._update_hud()
	await picture(dir,"blocked")
	use_connected(&"lesson_bench",1)
	check(kitchen.state.slots[&"lesson_bench"].item==Item.CUT_POTATO,"same physical prepared potato staged")
	cook_and_plate(&"fryer");use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==110,"actual first fries")
	use_connected(&"lesson_bench",1)
	check(kitchen.state.can_use(1,&"fryer") and not kitchen.state.can_use(1,&"fryer_2"),"only north fryer actually open")
	status(local,0,tr("Load %s")%tr("N fryer"))
	use_connected(&"lesson_bench",1)
	cook_and_plate(&"fryer_2");use_connected(&"lesson_bench3",1)
	kitchen.advance_work(maxf(0,18.01-kitchen.state.elapsed),{})
	use_connected(&"lesson_bench3",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235 and kitchen.state.clean_plates==2,"actual nuggets and auto returned plates")
	kitchen.advance_work(maxf(0,36.01-kitchen.state.elapsed),{})
	status(local,0,tr("Take chopped potato"));touch_usable(0,&"lesson_bench")
	await picture(dir,"queued")
	use_connected(&"lesson_bench",1)
	check(kitchen.state.held_item(1)==Item.CUT_POTATO and kitchen.state.can_use(1,&"fryer"),"same queued potato loadable; no recutting")
	status(local,0,tr("Load an empty fryer"));touch_usable(0,&"fryer")
	await picture(dir,"load")
	use_connected(&"fryer",1);load_batch(&"chicken",&"prep_2",&"fryer_2")
	cook_and_plate(&"fryer");use_connected(&"lesson_bench",1)
	cook_and_plate(&"fryer_2")
	check(kitchen.state.resolve_hand_plan(1,&"lesson_bench").x==State.HandAction.MERGE_PLATES,"actual legal combo merges two plates")
	status(local,0,tr("Merge the staged plate"));touch_label(0,&"lesson_bench","Merge")
	await picture(dir,"merge")
	use_connected(&"lesson_bench",1)
	check(kitchen.state.held_item(1)==Item.COMBO_DISH and kitchen.state.slots[&"lesson_bench"].item==Item.PLATE,"real merge retains blank")
	use_connected(&"lesson_bench3",1)
	use_connected(&"lesson_bench",1)
	check(kitchen.state.resolve_hand_plan(1,&"lesson_bench3").x==State.HandAction.PLATE_SWAP,"real same blank swaps for genuine meal")
	touch_label(0,&"lesson_bench3","Swap")
	await picture(dir,"swap")
	use_connected(&"lesson_bench3",1);use_connected(&"hatch",1)
	use_connected(&"lesson_bench3",1);use_connected(&"plates",1)
	check(kitchen.state.served==3 and kitchen.state.score==430 and kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"actual three dishes, 430, no waste, both plates restored")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2,"rival independent")
	# On second side older chicken has earlier burn but the first fries
	# ticket really expires before either batch. No synthetic timer writes.
	reset_room(local.kitchens[1])
	var load_target:=69.0-kitchen.state.rules.cook_time-kitchen.state.rules.burn_grace
	kitchen.advance_work(maxf(0,load_target-kitchen.state.rules.chop_time-kitchen.state.elapsed),{})
	load_batch(&"chicken",&"prep_2",&"fryer")
	load_batch(&"potato",&"prep",&"fryer_2")
	kitchen.advance_work(maxf(0,62.5-kitchen.state.elapsed),{})
	kitchen.refresh_world();use_connected(&"plates",1)
	var n:State.Slot=kitchen.state.slots[&"fryer"]
	var s:State.Slot=kitchen.state.slots[&"fryer_2"]
	var north_left:=kitchen.state.heat_time(n)+kitchen.state.rules.burn_grace-n.timer
	var south_left:=kitchen.state.heat_time(s)+kitchen.state.rules.burn_grace-s.timer
	check(n.item==Item.HOT_CHICKEN and s.item==Item.HOT_POTATO and north_left<south_left and kitchen.state.orders[0].expires_at-kitchen.state.elapsed<north_left,"actual earlier fries ticket vs older north batch")
	status(local,1,tr("Collect south fryer first"));touch_usable(1,&"fryer_2")
	await picture(dir,"ticket")
	var presenter:=Presenter.new()
	var start:=Time.get_ticks_usec()
	for i in 5000:presenter.race_fryer_status(kitchen.state,1)
	print("FRY QUEUE HUD 5000 usec ",Time.get_ticks_usec()-start," static MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
	TranslationServer.set_locale("en");status(local,1,"Collect south fryer first");await picture(dir,"english");TranslationServer.set_locale("zh_CN")
	use_connected(&"fryer_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.missed==0,"actual first order saved before expiry")
	use_connected(&"plates",1);use_connected(&"fryer",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235 and kitchen.state.food_burned==0,"actual both deadlines honored")
	load_batch(&"potato",&"prep",&"fryer")
	load_batch(&"chicken",&"prep_2",&"fryer_2")
	cook_and_plate(&"fryer")
	kitchen.advance_work(maxf(0,kitchen.state.rules.cook_time-kitchen.state.slots[&"fryer_2"].timer)+.03,{})
	use_connected(&"fryer_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==3 and kitchen.state.score==430 and kitchen.state.clean_plates==2,"other real three dishes same score")
	await picture(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual tie")
	local.restart();check(local.kitchens[0].state.clean_plates==2 and local.kitchens[1].state.clean_plates==2,"actual rematch")
	# A second fryer is empty while the first is cooking actual potatoes.
	# Chicken has a live ticket and is already chopped on its board.
	# Don't ask for a plate before a genuinely available parallel load.
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	kitchen.advance_work(maxf(0,18.01-kitchen.state.elapsed),{})
	use_connected(&"chicken",1);use_connected(&"prep_2",1,kitchen.state.rules.chop_time)
	load_batch(&"potato",&"prep",&"fryer")
	check(kitchen.state.slots[&"fryer"].item==Item.CUT_POTATO and kitchen.state.slots[&"fryer_2"].item==Item.EMPTY and kitchen.state.slots[&"prep_2"].item==Item.CUT_CHICKEN and kitchen.state.clean_plates==2 and kitchen.state.can_use(1,&"prep_2"),"real cooking north, empty south, chopped chicken and two clean plates")
	status(local,0,tr("Take chopped chicken"));touch_usable(0,&"prep_2")
	await picture(dir,"parallel_queue")
	use_connected(&"prep_2",1)
	check(kitchen.state.held_item(1)==Item.CUT_CHICKEN and kitchen.state.can_use(1,&"fryer_2"),"actual second fryer accepts queued chicken")
	use_connected(&"fryer_2",1)
	check(kitchen.state.slots[&"fryer_2"].item==Item.CUT_CHICKEN and kitchen.state.clean_plates==2,"both real batches cooking, untouched rack")
	# With only a duplicate cut of the already-cooking ingredient, retain
	# the normal plate advice; don't fill the second fryer unnecessarily.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[1])
	load_batch(&"potato",&"prep",&"fryer")
	use_connected(&"potato",1);use_connected(&"prep",1,kitchen.state.rules.chop_time)
	check(kitchen.state.slots[&"fryer"].item==Item.CUT_POTATO and kitchen.state.slots[&"fryer_2"].item==Item.EMPTY and kitchen.state.slots[&"prep"].item==Item.CUT_POTATO,"actual duplicate staged cut while same batch cooks")
	status(local,1,tr("Take a plate · collect ready food"))
	print("FRY QUEUE ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
