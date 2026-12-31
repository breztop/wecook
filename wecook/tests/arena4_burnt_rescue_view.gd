extends "res://tests/arena4_timer_view.gd"
## A dead fryer timer must not mask genuinely recoverable cooked food.
func burn(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)+.06,{})
	kitchen.refresh_world()
	check(slot.item==Item.BURNT,"actual fry batch burned naturally")
func hot(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.04,{})
	kitchen.refresh_world()
	check(slot.item in [Item.HOT_CHICKEN,Item.HOT_POTATO],"actual cooked batch still live")
func discard(side:int,id:StringName,dir:String,tag:String)->void:
	status(local,side,tr("Discard burnt food · try again"))
	touch_usable(side,id);await frame(dir,tag+"_burnt")
	use_connected(id,1)
	check(kitchen.state.held_item(1)==Item.BURNT,"actual burnt food picked up")
	status(local,side,tr("Discard burnt food · try again"))
	touch_usable(side,&"waste");use_connected(&"waste",1)
	check(kitchen.state.food_burned==1 and kitchen.state.food_discarded==1 and kitchen.state.slots[id].item==Item.EMPTY,"same burnt batch discarded")
func finish_menu()->void:
	kitchen.advance_work(maxf(0,18.01-kitchen.state.elapsed),{})
	load_batch(&"chicken",&"prep_2",&"fryer_2");cook_and_plate(&"fryer_2");use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235,"actual nuggets after recovered fries")
	kitchen.advance_work(maxf(0,36.01-kitchen.state.elapsed),{})
	load_batch(&"potato",&"prep",&"fryer");load_batch(&"chicken",&"prep_2",&"fryer_2")
	cook_and_plate(&"fryer");hot(&"fryer_2");use_connected(&"fryer_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==3 and kitchen.state.score==430 and kitchen.state.clean_plates==2 and kitchen.state.missed==0,"actual complete menu 430 and both auto plates")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	var locale:="en" if "--english" in args else "zh_CN"
	root.size=Vector2i(1200,675)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(3);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[3],"actual fourth flag")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual two separate kitchens")
	if not is_instance_valid(local):quit(1);return
	TranslationServer.set_locale(locale)
	check(TranslationServer.get_locale()==locale,"actual explicit locale")
	print("FRY RESCUE locale ",TranslationServer.get_locale()," ready ",tr("Take a plate · collect ready food"))
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual input mode")
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==25 and kitchen.state.clean_plates==2 and kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==65,"same real original 25 fixtures and plates")
	reset_room(local.kitchens[0])
	load_batch(&"chicken",&"prep_2",&"fryer");burn(&"fryer")
	load_batch(&"potato",&"prep",&"fryer_2");hot(&"fryer_2")
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==2 and kitchen.state.can_use(1,&"plates") and kitchen.state.slots[&"fryer"].item==Item.BURNT and kitchen.state.matching_order(Item.FRIES_DISH)>=0,"real rack + live fries + dead chicken")
	status(local,0,tr("Take a plate · collect ready food"));touch_usable(0,&"plates");await frame(dir,"rack_rescue")
	use_connected(&"plates",1);touch_usable(0,&"fryer_2");use_connected(&"fryer_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==110 and kitchen.state.slots[&"fryer"].item==Item.BURNT,"real hot fries saved and original burnt batch remains")
	await discard(0,&"fryer",dir,"rack")
	finish_menu()
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2,"rival actual state unchanged")
	reset_room(local.kitchens[1])
	load_batch(&"potato",&"prep",&"fryer_2");cook_and_plate(&"fryer_2");use_connected(&"lesson_bench",1)
	load_batch(&"chicken",&"prep_2",&"fryer");burn(&"fryer")
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"lesson_bench"].item==Item.FRIES_DISH and kitchen.state.matching_order(Item.FRIES_DISH)>=0 and kitchen.state.resolve_hand(1,&"lesson_bench")==State.HandAction.SURFACE_TAKE,"actual staged matching fries + burnt")
	status(local,1,tr("Collect a staged meal"));touch_usable(1,&"lesson_bench");await frame(dir,"staged_rescue")
	use_connected(&"lesson_bench",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==110 and kitchen.state.slots[&"fryer"].item==Item.BURNT,"actual staged order delivered before dead batch")
	await discard(1,&"fryer",dir,"staged")
	finish_menu()
	await frame(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual independent tie")
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	use_connected(&"plates",1);use_connected(&"lesson_bench",1);use_connected(&"plates",1);use_connected(&"lesson_bench3",1)
	load_batch(&"chicken",&"prep_2",&"fryer_2");burn(&"fryer_2")
	load_batch(&"potato",&"prep",&"fryer");hot(&"fryer")
	check(kitchen.state.clean_plates==0 and kitchen.state.slots[&"lesson_bench"].item==Item.PLATE and kitchen.state.slots[&"lesson_bench3"].item==Item.PLATE and kitchen.state.resolve_hand(1,&"lesson_bench")==State.HandAction.SURFACE_TAKE,"real two staged clean plates, no virtual rack")
	status(local,0,tr("Collect a clean plate from a counter"));touch_usable(0,&"lesson_bench");await frame(dir,"counter_rescue")
	use_connected(&"lesson_bench",1);use_connected(&"fryer",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==110 and kitchen.state.clean_plates==1 and kitchen.state.slots[&"lesson_bench3"].item==Item.PLATE,"same actual staged plate rescued food")
	await discard(0,&"fryer_2",dir,"counter")
	use_connected(&"lesson_bench3",1);use_connected(&"plates",1)
	check(kitchen.state.clean_plates==2,"actual both plates restored")
	# The cook may already be holding a plate when the last batch burns.
	# A plate cannot pick up burnt food; the next legal action is return.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	load_batch(&"potato",&"prep",&"fryer");use_connected(&"plates",1)
	burn(&"fryer")
	check(kitchen.state.held_item(1)==Item.PLATE and not kitchen.state.can_use(1,&"fryer"),"held clean plate cannot collect dead batch")
	check(kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER and kitchen.state.can_use(1,&"plates"),"actual legal plate return")
	status(local,0,tr("Return clean plate"));touch_usable(0,&"plates");await frame(dir,"return_before_discard")
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==2,"actual plate returned")
	await discard(0,&"fryer",dir,"return")
	print("FRY RESCUE checks ",checks," failures ",failures)
	game.queue_free()
	for _i in 15:
		await process_frame
		if not dir.is_empty():await RenderingServer.frame_post_draw
	quit(int(failures>0))
