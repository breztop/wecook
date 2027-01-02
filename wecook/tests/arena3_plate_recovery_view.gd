extends "res://tests/arena3_staging_view.gd"
## Actual finite plates already on counters and independent real pot deadlines.
func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	if is_instance_valid(local) and local.phase==local.Phase.PLAYING:
		for i in local.kitchens.size():
			var state:State=local.kitchens[i].state
			var ledger:=tr("Clean %d/%d · Return %d · Sink %d")%[state.clean_plates,state.rules.plate_stock,state.awaiting_pickup,state.in_sink]
			check_plate_panel(local,i,ledger)
	print("HEAT RECOVERY RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(844,390) if "--small" in args else Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(2);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[2],"real arena flag and preview")
	game.page.preview.render_now();await picture(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"real independent split from arena flag")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	# Both existing plates are on real countertops, not in rack or return.
	use_connected(&"plates",1);use_connected(&"work_4",1)
	use_connected(&"plates",1);use_connected(&"work_5",1)
	check(kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==0 and kitchen.state.slots[&"work_4"].item==Item.PLATE and kitchen.state.slots[&"work_5"].item==Item.PLATE,"real two blank counters")
	use_connected(&"fish",1);use_connected(&"prep",1,kitchen.state.rules.chop_time)
	check(kitchen.state.slots[&"prep"].item==Item.CUT_FISH and kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.resolve_hand(1,&"work_4")==State.HandAction.SURFACE_TAKE,"real cut and recoverable plate")
	feedback(0,tr("Take staged clean plate"));touch_ready(0,&"work_4")
	await picture(dir,"recover")
	use_connected(&"work_4",1)
	check(kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND,"real plate accepts fish directly on board")
	feedback(0,tr("Plate sliced fish"));touch_ready(0,&"prep")
	await picture(dir,"board")
	use_connected(&"prep",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==100 and kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==1,"first actual dish and one dirty, other blank still available")
	start_rice(&"stove")
	chop(&"fish",&"prep",1)
	check(kitchen.state.resolve_hand_plan(1,&"work_5").y==State.FoodOp.COMBINE_SURFACE,"held fish combines with actual counter plate")
	feedback(0,tr("Use staged clean plate"));touch_ready(0,&"work_5")
	await picture(dir,"surface")
	use_connected(&"work_5",1)
	check(kitchen.state.slots[&"work_5"].item==Item.FISH_PLATE and kitchen.state.clean_plates==0,"real existing plate consumed, no stock injection")
	use_connected(&"work_5",1);use_connected(&"nori",1)
	hot(&"stove");use_connected(&"stove",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL,"real sushi")
	kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{});use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.awaiting_pickup==2,"both real dishes before deadlines")
	use_connected(&"returns",1);use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"actual two plates washed")
	check(local.kitchens[1].state.clean_plates==2 and local.kitchens[1].state.served==0,"opponent remains independent")
	await picture(dir,"wash")
	# On other side put finished sashimi on matching counter, burn only
	# north pot, then make east pot hot with safely >3s remaining.
	reset_room(local.kitchens[1])
	fish_plate();use_connected(&"work_4",1)
	start_rice(&"stove")
	kitchen.advance_work(kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace-2.0,{})
	start_rice(&"stove_3");hot(&"stove_3")
	check(kitchen.state.slots[&"stove"].item==Item.POT_BURNT and kitchen.state.slots[&"stove_3"].item==Item.POT_READY,"burnt north, fresh east")
	check(kitchen.state.heat_time(kitchen.state.slots[&"stove_3"])+kitchen.state.rules.burn_grace-kitchen.state.slots[&"stove_3"].timer>3,"fresh rice is not actually urgent")
	feedback(1,tr("Take staged %s")%tr("Fish sashimi"))
	await picture(dir,"burnt")
	use_connected(&"work_4",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==100,"matched staged dish not delayed by unrelated burnt pot")
	# West pot reaches hot later than east. A blank in hand can add
	# either; the specific earliest actual deadline must be shown.
	start_rice(&"stove_2");hot(&"stove_2")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"stove_2")==State.HandAction.COMBINE and kitchen.state.resolve_hand(1,&"stove_3")==State.HandAction.COMBINE,"both real pots legally combine")
	check(kitchen.state.slots[&"stove_3"].timer>kitchen.state.slots[&"stove_2"].timer,"east actually expires first")
	feedback(1,tr("Add rice · %s first")%tr("E pot"));touch_ready(1,&"stove_3")
	await picture(dir,"earliest")
	var presenter:=Presenter.new()
	var micro_start:=Time.get_ticks_usec()
	for i in 5000:presenter.race_heat_status(kitchen.state,1)
	print("HEAT RECOVERY HUD 5000 calls usec ",Time.get_ticks_usec()-micro_start," static MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
	TranslationServer.set_locale("en");feedback(1,"Add rice · E pot first");await picture(dir,"english");TranslationServer.set_locale("zh_CN")
	use_connected(&"stove_3",1);use_connected(&"nori",1)
	use_connected(&"work_4",1);chop(&"fish",&"prep",1);use_connected(&"work_4",1);use_connected(&"work_4",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL,"earliest rice used to finish real sushi")
	use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255,"rival same two on-time dishes")
	check(kitchen.state.slots[&"stove"].item==Item.POT_BURNT and kitchen.state.food_burned==1,"real only one burnt pot")
	use_connected(&"stove",1);use_connected(&"waste",1);use_connected(&"stove",1)
	check(kitchen.state.slots[&"stove"].item==Item.POT and kitchen.state.food_discarded==1,"real burnt recovery")
	use_connected(&"returns",1);use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"rival real washed plates")
	var empty_work:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty_work)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual equal outcome")
	local.restart();check(local.kitchens[0].state.clean_plates==2 and local.kitchens[1].state.clean_plates==2,"rematch resets real plates")
	await picture(dir,"restart")
	# A burnt rice pot cannot be recovered while carrying a clean plate.
	# Exercise the actual finite rack/drain hand plans and preserve legitimate
	# priority when real sliced fish is available before the burnt cleanup.
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	start_rice(&"stove");kitchen.advance_work(kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace+.1,{})
	check(kitchen.state.slots[&"stove"].item==Item.POT_BURNT,"actual lone burnt rice pot")
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.PLATE and kitchen.state.resolve_hand(1,&"stove")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"blank cannot clear burnt rice, can return to rack")
	feedback(0,tr("Return clean plate"));touch_ready(0,&"plates")
	await picture(dir,"return_blank")
	use_connected(&"plates",1);use_connected(&"stove",1);use_connected(&"waste",1);use_connected(&"stove",1)
	check(kitchen.state.clean_plates==2 and kitchen.state.slots[&"stove"].item==Item.POT and kitchen.state.food_discarded==1,"real recovery returns both physical blank plates and reusable pot")
	start_rice(&"stove");kitchen.advance_work(kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace+.1,{})
	use_connected(&"fish",1);use_connected(&"prep",1,kitchen.state.rules.chop_time)
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"prep")==State.HandAction.COMBINE,"real sliced fish remains legal while rice burnt")
	feedback(0,tr("Plate sliced fish"));touch_ready(0,&"prep")
	await picture(dir,"blank_live_fish")
	use_connected(&"prep",1)
	check(kitchen.state.held_item(1)==Item.FISH_PLATE,"real plate still prioritizes valid ingredient")
	print("HEAT RECOVERY checks ",checks," failures ",failures)
	game.queue_free();await process_frame;quit(int(failures>0))
