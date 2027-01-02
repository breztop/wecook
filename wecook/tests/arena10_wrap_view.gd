extends "res://tests/arena9_pasta_view.gd"
## Actual map and local split arena. Shared physical approach sampler and UI.
const FILLINGS := [&"beef",&"mushroom",&"chicken"]
const WRAP_DISHES := [Item.BEEF_WRAP_DISH,Item.MUSHROOM_WRAP_DISH,Item.CHICKEN_WRAP_DISH]
const Audit := preload("res://tests/support/fixture_footprint.gd")
const WRAP_HOT := [Item.HOT_BEEF,Item.HOT_MUSHROOM,Item.SEARED_CHICKEN]

func make_wrap(recipe:int,pot:StringName,pan:StringName,board:StringName,rack:StringName,dir:String,side:int)->void:
	use_connected(&"rice",1)
	use_connected(pot,1)
	check(kitchen.state.slots[pot].item==Item.POT_RAW,"actual rice pot loaded")
	use_connected(FILLINGS[recipe],1)
	use_connected(board,1,kitchen.state.rules.chop_time)
	use_connected(board,1)
	use_connected(pan,1)
	if not dir.is_empty():await frame(dir,"heat")
	var a:State.Slot=kitchen.state.slots[pot];var b:State.Slot=kitchen.state.slots[pan]
	kitchen.advance_work(maxf(kitchen.state.heat_time(a)-a.timer,kitchen.state.heat_time(b)-b.timer)+.03,{})
	kitchen.refresh_world()
	check(a.item==Item.POT_READY and b.item==WRAP_HOT[recipe],"actual two cooked components")
	use_connected(rack,1)
	use_connected(pot,1)
	touch_usable(side,&"wrap")
	if not dir.is_empty() and recipe==0:await frame(dir,"wrap_action")
	use_connected(&"wrap",1)
	check(kitchen.state.held_item(1)==Item.RICE_WRAP_DISH and a.item==Item.POT,"neutral rice wrap and vessel retained")
	use_connected(&"bench_4",1)
	check(kitchen.state.slots[&"bench_4"].item==Item.RICE_WRAP_DISH,"real assembly island staging")
	use_connected(&"bench_4",1)
	touch_usable(side,pan)
	if not dir.is_empty() and recipe==0:await frame(dir,"combine_action")
	use_connected(pan,1)
	check(kitchen.state.held_item(1)==WRAP_DISHES[recipe] and b.item==Item.SKILLET,"real assembled burrito and pan retained")
	if not dir.is_empty():await frame(dir,"assembled_"+str(recipe))
	kitchen.advance_work(maxf(0,34.01*recipe-kitchen.state.elapsed),{})
	use_connected(&"hatch",1)
	check(kitchen.state.served==recipe+1,"actual matching service")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var rules:State.Rules=load(Arena.SOURCES[9])
	check(rules.validation_error().is_empty(),"tenth rules validated")
	for seconds in Match.DURATIONS:
		var selected:=Match.rules_for(rules,seconds)
		check(selected.order_schedule.size()==Match.ticket_count(seconds,34) and selected.order_schedule[2].y==2 and selected.order_schedule[3].y==0 and selected.plate_stock==2 and not selected.auto_plates,"same schedule for each match duration")
	check(Modes.create(&"versus_wrap").independent_local and Modes.create(&"versus_wrap").kitchen_scene_path==Arena.SCENES[9],"registered tenth independent mode")
	check(District.ARENA_STOPS.slice(0,9)==[Vector3(-8,0,0),Vector3(8,0,0),Vector3(0,0,7.4),Vector3(8,0,7.4),Vector3(-8,0,7.4),Vector3(0,0,0),Vector3(8,0,14.0),Vector3(-8,0,14.0),Vector3(0,0,17.2)],"nine existing stops unchanged")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	game._district=&"arena";game._show_map(false);await process_frame
	check(game.page.route.flags.size()==10,"ten real flags")
	game.page.park(6)
	drive_to(game.page.route,game.page.route.stop(9))
	game.page.park(9);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[9],"actual map preview registry")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null,"actual tenth preview")
	await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"independent local kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch or desktop controls")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.scene_file_path==Arena.SCENES[9] and kitchen.state.clean_plates==2,"same venue finite plates")
		check(kitchen.stations.size()==24,"23 authored stations plus real drain")
		var boxes:Array=[]
		for station in kitchen.stations.values():
			var footprint:=Audit.scan(station)
			check(footprint.complete,"actual supported box collider "+str(station.station_id))
			boxes.append_array(footprint.boxes)
		check(boxes.size()==24 and Audit.overlaps(boxes).solid.is_empty(),"including drain, 24 box colliders without overlap")
		measures.append([regions[1].size(),route([&"rice",&"stove",&"beef",&"prep",&"pan",&"plates",&"stove",&"wrap",&"bench_4",&"pan",&"hatch"]),route([&"rice",&"stove_2",&"chicken",&"prep_2",&"pan_2",&"plates",&"stove_2",&"wrap",&"bench_4",&"pan_2",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"hatch"])])
	check(measures[0]==measures[1] and measures[0].all(func(v):return v<100000),"same connected actual routes")
	print("WRAP FAIRNESS ",measures," stations ",kitchen.stations.size())
	await frame(dir,"ready")
	for side in 2:
		reset_room(local.kitchens[side])
		await make_wrap(0,&"stove",&"pan",&"prep",&"plates",dir if side==0 else "",side)
		await make_wrap(1,&"stove_2",&"pan_2",&"prep_2",&"plates","",side)
		wash_both()
		if side==0:await frame(dir,"wash")
		await make_wrap(2,&"stove",&"pan",&"prep",&"drain",dir if side==0 else "",side)
		check(kitchen.state.served==3 and kitchen.state.clean_plates==1 and kitchen.state.food_burned==0 and kitchen.state.food_discarded==0,"three genuine recipes and conserved stock")
		print("WRAP LOCAL ",side," score ",kitchen.state.score," served ",kitchen.state.served)
	check(local.kitchens[0].state.score==local.kitchens[1].state.score,"equal actual score")
	# Actual result uses the shared finalization; only remaining time accelerated.
	for room:Kitchen in local.kitchens:room.advance_work(300-room.state.elapsed,{})
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0 and local.round_data.totals[Match.Stat.SERVED]==3 and local.round_data.totals[Match.Stat.COUNT+Match.Stat.SERVED]==3,"both actual local service tallies")
	await frame(dir,"result")
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for room in local.kitchens:
		reset_room(room)
		var cook:=kitchen.cooks[1];var source:=kitchen.stations[&"rice"]
		var cell:Vector2i=approaches[&"rice"][0]
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59);cook.face(source.position-cook.position)
	await physics_frame
	local.set_physics_process(true)
	Input.action_press("use_station");Input.action_press("use_station_p2")
	await create_timer(.17).timeout
	Input.action_release("use_station");Input.action_release("use_station_p2")
	check(local.kitchens[0].state.held_item(1)==Item.RICE and local.kitchens[1].state.held_item(1)==Item.RICE,"both real local seat inputs")
	# Actual third serving of uncooked rice cannot load either occupied pot.
	local.set_physics_process(false)
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false);reset_room(local.kitchens[0])
	use_connected(&"rice",1);use_connected(&"stove",1)
	use_connected(&"rice",1);use_connected(&"stove_2",1)
	use_connected(&"rice",1)
	check(kitchen.state.held_item(1)==Item.RICE and not kitchen.state.can_use(1,&"stove") and not kitchen.state.can_use(1,&"stove_2"),"both actual rice pots block third portion")
	check(kitchen.state.resolve_hand(1,&"bench_4")==State.HandAction.SURFACE_PLACE,"actual legal rice staging")
	touch_usable(0,&"bench_4")
	feedback(local,0,tr("Stage item · free hands"))
	await frame(dir,"blocked_rice")
	use_connected(&"bench_4",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"bench_4"].item==Item.RICE,"actual staged rice preserved")
	kitchen.advance_work(kitchen.state.rules.boil_time+.01,{})
	use_connected(&"plates",1);use_connected(&"stove",1);use_connected(&"wrap",1)
	use_connected(&"bench_3",1);use_connected(&"bench_4",1)
	check(kitchen.state.held_item(1)==Item.RICE and kitchen.state.can_use(1,&"stove"),"same rice, one actual pot now free")
	feedback(local,0,tr("Cook rice"))
	await frame(dir,"available_rice")
	use_connected(&"stove",1)
	check(kitchen.state.slots[&"stove"].item==Item.POT_RAW and kitchen.state.slots[&"bench_4"].item==Item.EMPTY,"same staged portion now cooking")
	game.queue_free();await process_frame
	print("WRAP ARENA LOCAL ",checks," checks ",failures," failures")
	quit(int(failures>0))
