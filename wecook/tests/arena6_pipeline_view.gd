extends "res://tests/arena6_pizza_view.gd"
var local
func cue(side:int,token:String,urgent:=false)->void:
	feedback(local,side,token,urgent)
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.get_global_rect().grow(.1).encloses(label.get_global_rect()) and local.views[side].get_visible_rect().grow(.1).encloses(panel.get_global_rect()),"real shaped HUD inside panel and viewport")
	check(label.get_minimum_size().x<=label.size.x+.1 and label.get_minimum_size().y<=label.size.y+.1,"actual shaped pizza text fits")
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	if is_instance_valid(local):
		for i in local.kitchens.size():local._frame_side(i)
		local._update_hud()
	await snap(dir,name)
func wait_hot(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	if slot.item in [Item.BASE_7,Item.BASE_15,Item.BASE_23]:kitchen.advance_work(maxf(0,kitchen.state.rules.bake_time-slot.timer)+.01,{})
	kitchen.refresh_world()
	check(slot.item in [Item.HOT_PIZZA,Item.HOT_SALAMI_PIZZA,Item.HOT_CHICKEN_PIZZA],"actual baked pizza in oven")
func touch_usable(side:int,id:StringName)->void:
	if local.pads.is_empty():return
	var station=kitchen.stations[id];var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id;local.pads[side].update_actions(kitchen,1)
			check(local.pads[side].available and kitchen.state.can_use(1,id),"actual touch ready for recommended station")
			return
	check(false,"actual recommended station focus")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(5);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[5],"formal sixth arena entry preview")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual independent two kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch/desktop input")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==20 and kitchen.state.clean_plates==2 and not kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==110,"same real 20 stations, 2 finite plates")
		measures.append([regions[1].size(),route([&"dough",&"prep",&"tray",&"tomato",&"prep",&"tray",&"cheese",&"prep",&"tray",&"oven",&"plates",&"oven",&"hatch",&"oven",&"tray"]),route([&"sausage",&"prep_2",&"tray_2",&"dough",&"prep",&"tray_2",&"tomato",&"prep",&"tray_2",&"cheese",&"prep",&"tray_2",&"oven_2",&"plates",&"oven_2",&"hatch",&"oven_2",&"tray_2"]),route([&"hatch",&"returns",&"sink",&"drain",&"oven_2"])])
	check(measures[0]==measures[1],"actual unchanged fair paths")
	print("ARENA6 PIPELINE actual cells/routes ",measures)
	reset_room(local.kitchens[0])
	# Keep a complete meat tray staged safely; start the first pizza only after
	# both actual orders have been released. Next tray should target the uncovered meat.
	kitchen.advance_work(32.01,{})
	load_pizza(&"tray",&"oven",&"")
	check(kitchen.state.orders.size()==2 and kitchen.state.slots[&"oven"].item==Item.BASE_7,"actual first pizza in oven and second order live")
	cue(0,tr("Next tray: %s")%tr("Salami pizza"));await frame(dir,"next")
	# Real staged pizza with no matching ticket must not tell us to finish its plate.
	wait_hot(&"oven");use_connected(&"plates",1);use_connected(&"oven",1)
	use_connected(&"bench",1)
	check(kitchen.state.slots[&"bench"].item==Item.PIZZA_DISH and kitchen.state.clean_plates==1,"real matching plated pizza on counter")
	cue(0,tr("Take staged %s")%tr("Pizza"));touch_usable(0,&"bench");await frame(dir,"staged")
	use_connected(&"oven",1);use_connected(&"bench_2",1)
	check(kitchen.state.slots[&"bench_2"].item==Item.TRAY_0,"actual returned tray temporarily on ordinary counter")
	use_connected(&"bench",1);use_connected(&"hatch",1)
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"bench_2")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual held plate blocks staged empty tray and rack return legal")
	cue(0,tr("Return clean plate"));touch_usable(0,&"plates");await frame(dir,"free_plate")
	TranslationServer.set_locale("en");await process_frame;cue(0,tr("Return clean plate"));TranslationServer.set_locale("zh_CN");await process_frame
	use_connected(&"plates",1)
	cue(0,tr("Return tray from counter"));touch_usable(0,&"bench_2");await frame(dir,"return_tray")
	use_connected(&"bench_2",1);use_connected(&"tray",1)
	# Build both finished raw trays before baking, and load oven2 first.
	# This allows real dual-hot timing without bypassing shared assembly.
	for ingredient_id in [&"dough",&"tomato",&"cheese"]:topping(ingredient_id,&"tray_2",&"prep")
	check(kitchen.state.slots[&"tray_2"].item==Item.BASE_7,"actual incomplete-for-salami but legal plain base")
	cue(0,tr("Next tray: %s")%tr("Salami pizza"));await frame(dir,"upgrade")
	topping(&"sausage",&"tray_2",&"prep_2")
	use_connected(&"tray_2",1);use_connected(&"bench_3",1)
	check(kitchen.state.slots[&"bench_3"].item==Item.BASE_15,"actual fully assembled salami staged")
	cue(0,tr("Take staged pizza tray"));touch_usable(0,&"bench_3");await frame(dir,"raw_staged")
	for ingredient_id in [&"dough",&"tomato",&"cheese"]:topping(ingredient_id,&"tray",&"prep")
	use_connected(&"bench_3",1);use_connected(&"oven_2",1)
	kitchen.advance_work(4.0,{})
	use_connected(&"tray",1);use_connected(&"oven",1)
	wait_hot(&"oven")
	check(kitchen.state.slots[&"oven_2"].item==Item.HOT_SALAMI_PIZZA and kitchen.state.slots[&"oven_2"].timer>kitchen.state.slots[&"oven"].timer,"actual two ovens warm in reverse order")
	use_connected(&"plates",1)
	cue(0,tr("Plate oven %d first")%2);touch_usable(0,&"oven_2");await frame(dir,"dual_hot")
	TranslationServer.set_locale("en");await process_frame;cue(0,tr("Plate oven %d first")%2);await frame(dir,"english");TranslationServer.set_locale("zh_CN");await process_frame
	use_connected(&"oven_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==400 and kitchen.state.clean_plates==0,"real two plates consumed, second dish scored")
	# Oven1 is still hot, but plate stock has been exhausted. Real wash and
	# reuse before burn; recovered remaining trays are physically returned.
	cue(0,tr("Collect dirty plates at the return"),true);await frame(dir,"wash")
	use_connected(&"returns",1);use_connected(&"sink",1);use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"actual washed both plates")
	use_connected(&"drain",1);use_connected(&"oven",1)
	check(kitchen.state.held_item(1)==Item.PIZZA_DISH,"actual second baked pizza recovered after washing")
	# No current plain ticket: stage safely, preserving real plate, until next release.
	cue(0,tr("No matching order · stage it"));use_connected(&"bench",1);await frame(dir,"unmatched")
	use_connected(&"oven",1);use_connected(&"tray",1)
	use_connected(&"oven_2",1);use_connected(&"tray_2",1)
	check(kitchen.state.slots[&"tray"].item==Item.TRAY_0 and kitchen.state.slots[&"tray_2"].item==Item.TRAY_0,"actual two empty tray returns")
	kitchen.advance_work(maxf(0,96.01-kitchen.state.elapsed),{})
	cue(0,tr("Take staged %s")%tr("Pizza"));use_connected(&"bench",1);use_connected(&"hatch",1)
	check(kitchen.state.served==3 and local.kitchens[1].state.served==0,"real third dish and independent rival")
	await frame(dir,"score")
	# Real early staged ticket and a later hot cooker: swap a held plate to
	# an earlier-expiring plated meal, leaving the empty plate on that bench.
	reset_room(local.kitchens[1]);load_pizza(&"tray",&"oven",&"");wait_hot(&"oven")
	use_connected(&"plates",1);use_connected(&"oven",1);use_connected(&"bench",1)
	use_connected(&"oven",1);use_connected(&"tray",1)
	kitchen.advance_work(maxf(0,72.0-kitchen.state.elapsed),{})
	load_pizza(&"tray_2",&"oven_2",&"sausage");wait_hot(&"oven_2");use_connected(&"plates",1)
	check(kitchen.state.orders[0].expires_at-kitchen.state.elapsed<18 and kitchen.state.resolve_hand(1,&"bench")==State.HandAction.PLATE_SWAP,"actual older staged ticket and usable plate exchange")
	cue(1,tr("Swap for a staged meal"));touch_usable(1,&"bench");await frame(dir,"earlier")
	use_connected(&"bench",1);use_connected(&"hatch",1)
	check(kitchen.state.slots[&"bench"].item==Item.PLATE,"actual exchange preserves plate")
	cue(1,tr("Take staged clean plate"));touch_usable(1,&"bench")
	use_connected(&"bench",1);use_connected(&"oven_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==400,"actual second rival two dishes")
	await frame(dir,"both_score")
	print("ARENA6 PIPELINE ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
