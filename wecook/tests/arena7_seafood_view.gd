extends "res://tests/arena6_pizza_view.gd"
var local
func cue(side:int,token:String,urgent:=false)->void:
	feedback(local,side,token,urgent)
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.get_global_rect().grow(.1).encloses(label.get_global_rect()) and local.views[side].get_visible_rect().grow(.1).encloses(panel.get_global_rect()),"real shaped HUD inside panel and viewport")
	check(label.get_minimum_size().x<=label.size.x+.1 and label.get_minimum_size().y<=label.size.y+.1,"actual shaped seafood text fits")
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	if is_instance_valid(local):
		for i in local.kitchens.size():local._frame_side(i)
		local._update_hud()
	await snap(dir,name)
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
func load_seafood(crab:bool,id:StringName,side:int,dir:String)->void:
	var catch_id:=&"catch_crab" if crab else &"catch_lobster"
	touch_usable(side,catch_id)
	use_connected(catch_id,1)
	check(kitchen.state.held_item(1)==(Item.DIRTY_CRAB if crab else Item.DIRTY_LOBSTER),"real dirty catch")
	cue(side,tr("Rinse seafood"))
	if crab:await frame(dir,"catch")
	use_connected(&"rinse",1)
	check(kitchen.state.slots[&"rinse"].item==(Item.DIRTY_CRAB if crab else Item.DIRTY_LOBSTER),"real rinse input")
	cue(side,tr("Hold to rinse"))
	if crab:await frame(dir,"rinse")
	use_connected(&"rinse",1,State.RINSE_TIME)
	cue(side,tr("Take rinsed seafood"))
	use_connected(&"rinse",1)
	check(kitchen.state.held_item(1)==(Item.CRAB if crab else Item.LOBSTER_RAW),"real clean seafood")
	if crab:
		check(not kitchen.state.can_use(1,id),"clean crab must still be cut")
		cue(side,tr("Chop the clean crab"))
		use_connected(&"prep",1,kitchen.state.rules.chop_time)
		use_connected(&"prep",1)
		check(kitchen.state.held_item(1)==Item.CUT_CRAB,"real cut crab")
		await frame(dir,"crab")
	else:
		check(kitchen.state.can_use(1,id),"clean lobster skips board")
	cue(side,tr("Steam the prepared seafood"))
	use_connected(id,1)
	check(kitchen.state.slots[id].item==(Item.CUT_CRAB if crab else Item.LOBSTER_RAW),"actual steam load")
func wait_hot(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.01,{})
	kitchen.refresh_world()
	check(slot.item in [Item.HOT_STEAMED_CRAB,Item.HOT_STEAMED_LOBSTER],"actual cooked seafood")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var rules:State.Rules=load(Arena.SOURCES[6])
	check(rules.validation_error().is_empty(),"valid seventh arena rules")
	for seconds in Match.DURATIONS:
		var selected:=Match.rules_for(rules,seconds)
		check(selected.order_schedule.size()==Match.ticket_count(seconds,24) and selected.order_schedule[2].y==0 and selected.order_schedule[3].y==1 and selected.ticket_lifetime==90 and selected.plate_stock==3 and not selected.auto_plates,"same alternating timetable all match lengths")
	check(Modes.create(&"versus_seafood").independent_local and Modes.create(&"versus_seafood").kitchen_scene_path==Arena.SCENES[6],"actual new independent room mode")
	check(Modes.create(&"versus_unknown")==null,"unknown mode safely refused")
	check(District.ARENA_STOPS.slice(0,6)==[Vector3(-8,0,0),Vector3(8,0,0),Vector3(0,0,7.4),Vector3(8,0,7.4),Vector3(-8,0,7.4),Vector3(0,0,0)],"old six flag coordinates intact")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(3)
	var road=game.page.route
	for i in 360:
		var delta:Vector3=road.stop(6)-road.target
		if delta.length()<.24:break
		road.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
	check(road.target.distance_to(road.stop(6))<.4,"actual van drives southeast spur from fourth to seventh")
	game.page.park(6);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[6],"formal seventh arena entry preview")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null,"actual seventh kitchen preview")
	await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual independent local split entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual desktop or touch controls")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.scene_file_path==Arena.SCENES[6] and kitchen.state.clean_plates==3,"same scene and real three plates")
		check(kitchen.stations[&"catch_crab"].outline_focus and kitchen.stations[&"catch_lobster"].outline_focus,"both use shared pool outline and collision")
		measures.append([regions[1].size(),route([&"catch_crab",&"rinse",&"prep",&"steam",&"plates",&"steam",&"hatch"]),route([&"catch_lobster",&"rinse",&"steam_2",&"plates",&"steam_2",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"plates"])])
	check(measures[0]==measures[1] and measures[0].all(func(n):return n<100000),"actual identical connected physical routes")
	print("ARENA7 SEAFOOD cells/routes ",measures," stations ",kitchen.stations.size())
	for side in 2:
		reset_room(local.kitchens[side]);kitchen.advance_work(24.1,{})
		cue(side,tr("Catch crab · rinse · chop · steam"))
		# Both actual steamers used concurrently, opposite sides between players.
		var first:=&"steam" if side==0 else &"steam_2"
		var second:=&"steam_2" if side==0 else &"steam"
		await load_seafood(true,first,side,dir if side==0 else "")
		cue(side,tr("Catch lobster · rinse · steam"))
		await frame(dir,"next_lobster_%d"%side)
		await load_seafood(false,second,side,dir if side==0 else "")
		cue(side,tr("Prepare a clean plate"))
		wait_hot(second)
		check(kitchen.state.slots[first].item==Item.HOT_STEAMED_CRAB and kitchen.state.slots[second].item==Item.HOT_STEAMED_LOBSTER,"actual two independently hot steamers")
		use_connected(&"plates",1)
		cue(side,tr("Plate steamer %d first")%(side+1));touch_usable(side,first)
		await frame(dir,"dual_hot_%d"%side)
		use_connected(first,1)
		check(kitchen.state.held_item(1)==Item.STEAMED_CRAB_DISH,"actual canonical plated crab")
		cue(side,tr("Serve the finished dish"))
		use_connected(&"hatch",1)
		use_connected(&"plates",1);cue(side,tr("Plate the hot seafood"))
		use_connected(second,1);check(kitchen.state.held_item(1)==Item.STEAMED_LOBSTER_DISH,"actual canonical plated lobster")
		await frame(dir,"lobster_%d"%side)
		use_connected(&"hatch",1)
		check(kitchen.state.served==2 and kitchen.state.score==280 and kitchen.state.clean_plates==1 and kitchen.state.awaiting_pickup==2,"real 280 two dishes, two dirty plates")
		use_connected(&"returns",1);cue(side,tr("Bring dirty plates to the sink"))
		use_connected(&"sink",1);use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
		check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2 and kitchen.state.clean_plates==3,"real two washes restore three plates")
		use_connected(&"drain",1);use_connected(&"plates",1)
		check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==3,"actual clean plate returned to rack")
		await frame(dir,"wash_%d"%side)
		if side==0:check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==3,"other kitchen unaffected")
	TranslationServer.set_locale("en");await process_frame;cue(1,"Clean 3/3");await frame(dir,"english");TranslationServer.set_locale("zh_CN");await process_frame
	await frame(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual equal result")
	local.restart();check(local.kitchens[0].state.clean_plates==3 and local.kitchens[1].state.served==0,"actual rematch inventory")
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	await load_seafood(true,&"steam",0,"")
	kitchen.advance_work(kitchen.state.rules.steam_time+kitchen.state.rules.burn_grace+.02,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"steam"].item==Item.BURNT,"actual missed steam window produces shared burnt food")
	cue(0,tr("Clear burnt seafood · reuse steamer"),true);await frame(dir,"burnt")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"steam")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual held plate blocks burnt steamer but can be returned")
	var before_plate:=kitchen.state.clean_plates
	var cook=kitchen.cooks[1]
	var station=kitchen.stations[&"steam"]
	for cell in approaches[&"steam"]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==&"steam":break
	check(kitchen.target_for(cook)==&"steam","burnt steamer actually reachable")
	check(kitchen.try_interact_result(1,&"steam")==Kitchen.UseResult.REJECTED and kitchen.state.held_item(1)==Item.PLATE and kitchen.state.slots[&"steam"].item==Item.BURNT and kitchen.state.clean_plates==before_plate,"failed steam interaction preserves food and plate")
	kitchen.advance_work(2.1,{}) # expire actual rejection notice
	cue(0,tr("Return clean plate"),true);touch_usable(0,&"plates");await frame(dir,"burnt_plate")
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==3,"actual legal rack return preserves plates")
	use_connected(&"steam",1);check(kitchen.state.held_item(1)==Item.BURNT,"actual heater cleared")
	cue(0,tr("Clear burnt seafood · reuse steamer"))
	use_connected(&"waste",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"steam"].item==Item.EMPTY and kitchen.state.clean_plates==3,"actual waste recovery preserves three plates")
	await load_seafood(false,&"steam",0,"")
	wait_hot(&"steam");use_connected(&"plates",1);use_connected(&"steam",1)
	check(kitchen.state.held_item(1)==Item.STEAMED_LOBSTER_DISH,"actual same steamer reused for lobster")
	await frame(dir,"recovered")
	print("ARENA7 SEAFOOD ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
