extends "res://tests/arena7_seafood_view.gd"

func load_patty(id:StringName,side:int)->void:
	use_connected(&"beef",1)
	use_connected(&"prep",1,kitchen.state.rules.chop_time)
	use_connected(&"prep",1)
	check(kitchen.state.held_item(1)==Item.CUT_BEEF,"real chopped beef")
	cue(side,tr("Cook the cut beef"))
	touch_usable(side,id)
	use_connected(id,1)
	check(kitchen.state.slots[id].item==Item.PAN_BEEF and kitchen.state.held_item(1)==Item.EMPTY,"actual skillet loaded")
func wait_patty(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.01,{})
	kitchen.refresh_world()
	check(slot.item==Item.HOT_BEEF,"actual cooked patty")
func plate_patty(pan:StringName,rack:StringName)->void:
	use_connected(rack,1)
	use_connected(pan,1)
	check(kitchen.state.held_item(1)==Item.BEEF_DISH and kitchen.state.slots[pan].item==Item.SKILLET,"actual patty plated, original skillet retained")
	use_connected(&"bun",1)
	check(kitchen.state.held_item(1)==Item.BURGER_DISH,"canonical bun and beef burger")
func burger_topping(id:StringName,side:int)->void:
	use_connected(&"bench_2",1)
	use_connected(id,1)
	use_connected(&"prep_2",1,kitchen.state.rules.chop_time)
	use_connected(&"prep_2",1)
	check(kitchen.state.held_item(1)==(Item.CUT_CHEESE if id==&"cheese" else Item.CUT_LETTUCE),"real chopped topping")
	touch_usable(side,&"bench_2")
	use_connected(&"bench_2",1)
	check(kitchen.state.held_item(1)==Item.EMPTY,"canonical topping joins staged plate")
	use_connected(&"bench_2",1)
func wait_ticket(recipe:int)->void:
	kitchen.advance_work(maxf(0,28.0*recipe+.02-kitchen.state.elapsed),{})
	kitchen.refresh_world()
func wash_two(side:int)->void:
	check(kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"actual two finite plates depleted")
	cue(side,tr("Collect dirty plates at the return"))
	use_connected(&"returns",1)
	cue(side,tr("Bring dirty plates to the sink"))
	use_connected(&"sink",1)
	use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.clean_plates==2 and kitchen.state.drained_plates==2,"actual two washed plates")
func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	if is_instance_valid(local) and local.phase==local.Phase.PLAYING:
		for side in 2:
			var hud=local.huds[side];var panel:Control=hud.bottom.get_node("Feedback")
			if panel.visible:check(not panel.get_global_rect().intersects(hud.players[0].get_global_rect()),"postdraw hand and race feedback clear")
	print("BURGER RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var rules:State.Rules=load(Arena.SOURCES[7])
	check(rules.validation_error().is_empty(),"new rules valid")
	for seconds in Match.DURATIONS:
		var chosen:=Match.rules_for(rules,seconds)
		check(chosen.order_schedule.size()==Match.ticket_count(seconds,28) and chosen.order_schedule[3].y==0 and chosen.order_schedule[2].y==2 and chosen.ticket_lifetime==110 and chosen.plate_stock==2 and not chosen.auto_plates,"same alternating schedule and stock each duration")
	check(Modes.create(&"versus_burger").independent_local and Modes.create(&"versus_burger").kitchen_scene_path==Arena.SCENES[7],"actual registered independent eighth")
	check(Modes.create(&"versus_unknown")==null,"unknown mode safely refused")
	check(District.ARENA_STOPS.slice(0,7)==[Vector3(-8,0,0),Vector3(8,0,0),Vector3(0,0,7.4),Vector3(8,0,7.4),Vector3(-8,0,7.4),Vector3(0,0,0),Vector3(8,0,14.0)],"old seven stops unchanged")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if "--english" in args:
		TranslationServer.set_locale("en")
		check(TranslationServer.get_locale().begins_with("en") and tr("Cook the cut beef")=="Cook the cut beef","real English locale")
	game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(4)
	var road=game.page.route
	for i in 360:
		var delta:Vector3=road.stop(7)-road.target
		if delta.length()<.24:break
		road.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
	check(road.target.distance_to(road.stop(7))<.4,"actual van drives southwest eighth spur")
	game.page.park(7);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[7],"actual eighth preview matches registry")
	game.page.preview.render_now();check(game.page.preview.kitchen!=null,"actual eighth scene preview")
	await picture(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual split independent kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual desktop or touch input")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.scene_file_path==Arena.SCENES[7] and kitchen.state.clean_plates==2,"same actual venue and finite stock")
		check(kitchen.stations.size()==19 and kitchen.state.slots[&"pan"].item==Item.SKILLET and kitchen.state.slots[&"pan_2"].item==Item.SKILLET,"19 reachable stations and two real pans")
		measures.append([regions[1].size(),route([&"beef",&"prep",&"pan",&"plates",&"pan",&"bun",&"hatch"]),route([&"beef",&"prep",&"pan_2",&"plates",&"pan_2",&"bun",&"bench_2",&"cheese",&"prep_2",&"bench_2",&"lettuce",&"prep_2",&"bench_2",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"plates"])])
	check(measures[0]==measures[1] and measures[0].all(func(n):return n<100000),"mirror real capsule routes")
	print("BURGER FAIRNESS ",measures," stations ",kitchen.stations.size())
	for side in 2:
		reset_room(local.kitchens[side])
		var first:=&"pan" if side==0 else &"pan_2"
		var second:=&"pan_2" if side==0 else &"pan"
		var pics:=dir if side==0 else ""
		load_patty(first,side);load_patty(second,side)
		cue(side,tr("Prepare a clean plate"));await picture(pics,"parallel")
		# A third prepared patty is legitimate, but neither hot appliance accepts it.
		use_connected(&"beef",1);use_connected(&"prep",1,kitchen.state.rules.chop_time);use_connected(&"prep",1)
		check(kitchen.state.held_item(1)==Item.CUT_BEEF and not kitchen.state.can_use(1,first) and not kitchen.state.can_use(1,second),"actual third patty blocked by both loaded pans")
		check(kitchen.state.resolve_hand(1,&"bench_4")==State.HandAction.SURFACE_PLACE,"actual legal staging surface")
		cue(side,tr("Stage item · free hands"));touch_usable(side,&"bench_4");await picture(pics,"blocked_patty")
		use_connected(&"bench_4",1)
		check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"bench_4"].item==Item.CUT_BEEF,"staged actual cut beef conserved")
		wait_patty(second)
		check(kitchen.state.slots[first].item==Item.HOT_BEEF,"actual both hot")
		use_connected(&"plates",1)
		cue(side,tr("Plate pan %d first")%(1 if side==0 else 2));touch_usable(side,first);await picture(pics,"hot")
		use_connected(&"bench",1)
		use_connected(&"plates",1);use_connected(&"bench_2",1)
		check(kitchen.state.clean_plates==0 and kitchen.state.slots[&"bench"].item==Item.PLATE and kitchen.state.slots[&"bench_2"].item==Item.PLATE and kitchen.state.held_item(1)==Item.EMPTY,"both physical plates staged, no rack stock")
		cue(side,tr("Take staged clean plate"));touch_usable(side,&"bench");await picture(pics,"staged_blank")
		use_connected(&"bench",1)
		check(kitchen.state.held_item(1)==Item.PLATE,"actual staged plate recovered")
		cue(side,tr("Plate pan %d first")%(1 if side==0 else 2))
		use_connected(first,1);use_connected(&"bun",1)
		check(kitchen.state.held_item(1)==Item.BURGER_DISH,"canonical burger")
		cue(side,tr("Serve the finished dish"));await picture(pics,"basic")
		use_connected(&"bench",1)
		cue(side,tr("Take staged %s")%tr(kitchen.state.orders[0].recipe.title));touch_usable(side,&"bench");await picture(pics,"staged_burger")
		use_connected(&"bench",1)
		cue(side,tr("Serve the finished dish"))
		use_connected(&"hatch",1)
		check(kitchen.state.served==1 and kitchen.state.score==170,"actual first burger")
		plate_patty(second,&"bench_2")
		burger_topping(&"cheese",side)
		check(kitchen.state.held_item(1)==Item.CHEESEBURGER_DISH,"canonical cheeseburger")
		wait_ticket(1);cue(side,tr("Serve the finished dish"));await picture(pics,"cheese")
		use_connected(&"hatch",1)
		check(kitchen.state.served==2 and kitchen.state.score==370,"actual second cheese burger")
		await picture(pics,"depleted")
		wash_two(side);await picture(pics,"washed")
		wait_ticket(2);use_connected(&"bench_4",1);cue(side,tr("Cook the cut beef"));use_connected(first,1);wait_patty(first)
		plate_patty(first,&"drain")
		burger_topping(&"cheese",side);burger_topping(&"lettuce",side)
		check(kitchen.state.held_item(1)==Item.GREEN_BURGER_DISH,"canonical green burger")
		cue(side,tr("Serve the finished dish"));await picture(pics,"green")
		use_connected(&"hatch",1)
		check(kitchen.state.served==3 and kitchen.state.score==600 and kitchen.state.clean_plates==1 and kitchen.state.plates_washed==2,"actual three recipes and washed plate reuse")
		if side==0:check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2,"other independent side unchanged")
	await picture(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"real final tie")
	local.restart();check(local.kitchens[0].state.clean_plates==2 and local.kitchens[1].state.served==0,"actual clean rematch")
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0]);load_patty(&"pan",0)
	kitchen.advance_work(kitchen.state.rules.cook_time+kitchen.state.rules.burn_grace+.1,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"pan"].item==Item.PAN_BURNT,"actual burnt skillet")
	cue(0,tr("Clear the burnt pan"),true);await picture(dir,"burnt")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"pan")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"held clean plate blocks burnt pan but rack return is legal")
	var before_plate:=kitchen.state.clean_plates
	var cook=kitchen.cooks[1]
	var station=kitchen.stations[&"pan"]
	for cell in approaches[&"pan"]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==&"pan":break
	check(kitchen.target_for(cook)==&"pan","burnt pan actually reachable")
	check(kitchen.state.action_hint(1,&"pan")=="Set down your held item first","blocked burnt pan contextual hint reflects real held plate")
	check(kitchen.try_interact_result(1,&"pan")==Kitchen.UseResult.REJECTED and kitchen.state.held_item(1)==Item.PLATE and kitchen.state.slots[&"pan"].item==Item.PAN_BURNT and kitchen.state.clean_plates==before_plate,"failed pan interaction preserves skillet and plate")
	check(kitchen.state.notice_for(1)=="Set down your held item first","actual rejection notice reflects blocked interaction")
	await picture(dir,"burnt_reject")
	kitchen.advance_work(2.5,{}) # allow the canonical 2.4-second rejection notice to expire
	check(kitchen.state.notice_for(1).is_empty(),"return prompt no longer masked by rejection")
	cue(0,tr("Return clean plate"),true);touch_usable(0,&"plates");await picture(dir,"burnt_plate")
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==2,"actual rack return preserves plate stock")
	use_connected(&"pan",1);check(kitchen.state.held_item(1)==Item.PAN_BURNT,"actual burnt skillet held")
	use_connected(&"waste",1);check(kitchen.state.held_item(1)==Item.SKILLET,"actual returned empty skillet")
	cue(0,tr("Return empty pan"));use_connected(&"pan",1)
	check(kitchen.state.slots[&"pan"].item==Item.SKILLET,"same pan returned")
	await picture(dir,"recovered")
	print("ARENA8 BURGER ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
