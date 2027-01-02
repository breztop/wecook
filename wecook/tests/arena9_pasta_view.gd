extends "res://tests/arena7_seafood_view.gd"
## The real map and local arena, with reachable canonical commands. Thermal,
## order and closing-bell time advances are accelerated in this test only.
const KINDS := [&"tomato",&"mushroom",&"beef"]
const CUTS := [Item.CUT_TOMATO,Item.CUT_MUSHROOM,Item.CUT_BEEF]
const HOT_ITEMS := [Item.HOT_TOMATO,Item.HOT_MUSHROOM,Item.HOT_BEEF]
const DISHES := [Item.TOMATO_PASTA_DISH,Item.MUSHROOM_PASTA_DISH,Item.BEEF_PASTA_DISH]

func drive_to(road, target:Vector3)->void:
	for i in 360:
		var delta:Vector3=target-road.target
		delta.y=0
		if delta.length()<.21:break
		road.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
	road.vehicle.velocity=Vector3.ZERO
	check(road.target.distance_to(target)<.42,"real van drives new connection "+str(target))

# Assert the exact legal action and the actual shared touch button, not only a translated hint.
func pasta_button(side:int,id:StringName,title:String)->void:
	check(kitchen.state.can_use(1,id) and preload("res://ui/touch_pad.gd").station_verb(kitchen.state,1,id)==title,"canonical pasta button "+title)
	if local.pads.is_empty():return
	touch_usable(side,id)
	var pad:Control=local.pads[side]
	check(pad._button_title(&"use_station")==tr(title),"actual pasta touch title "+title)
	check(pad.get_theme_default_font().get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"actual pasta title fits")
	for c in tr(title):check(pad.get_theme_default_font().has_char(c.unicode_at(0)),"actual pasta button glyph "+c)

func pasta_load(recipe:int, pot:StringName, pan:StringName, board:StringName,side:int,dir:String)->void:
	use_connected(&"pasta",1)
	pasta_button(side,pot,"Boil pasta")
	if not dir.is_empty() and recipe==0:await frame(dir,"boil_button")
	use_connected(pot,1)
	check(kitchen.state.slots[pot].item==Item.PASTA_RAW,"actual pasta pot filled")
	use_connected(KINDS[recipe],1)
	use_connected(board,1,kitchen.state.rules.chop_time)
	use_connected(board,1)
	check(kitchen.state.held_item(1)==CUTS[recipe],"canonical chopped topping")
	use_connected(pan,1)
	check(kitchen.state.slots[pan].item==State.PAN_FOOD[CUTS[recipe]],"actual sauce pan filled")

func pasta_plate(recipe:int,pot:StringName,pan:StringName,rack:StringName,side:int,dir:String)->void:
	var a:State.Slot=kitchen.state.slots[pot]
	var b:State.Slot=kitchen.state.slots[pan]
	kitchen.advance_work(maxf(kitchen.state.heat_time(a)-a.timer,kitchen.state.heat_time(b)-b.timer)+.03,{})
	kitchen.refresh_world()
	check(a.item==Item.PASTA_READY and b.item==HOT_ITEMS[recipe],"actual pasta and topping cooked")
	use_connected(rack,1)
	use_connected(pot,1)
	check(kitchen.state.held_item(1)==Item.PASTA_DISH and a.item==Item.POT,"canonical pasta plated and vessel retained")
	pasta_button(side,pan,"Add topping")
	if not dir.is_empty() and recipe==0:await frame(dir,"topping_button")
	use_connected(pan,1)
	check(kitchen.state.held_item(1)==DISHES[recipe] and b.item==Item.SKILLET,"canonical cooked pasta dish and retained skillet")

func wash_both()->void:
	check(kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"two finite clean plates depleted")
	use_connected(&"returns",1)
	use_connected(&"sink",1)
	use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.clean_plates==2 and kitchen.state.drained_plates==2,"two real plates washed")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	var rules:State.Rules=load(Arena.SOURCES[8])
	check(rules.validation_error().is_empty(),"ninth rules validated")
	for seconds in Match.DURATIONS:
		var selected:=Match.rules_for(rules,seconds)
		check(selected.order_schedule.size()==Match.ticket_count(seconds,26) and selected.order_schedule[2].y==2 and selected.order_schedule[3].y==0 and selected.plate_stock==2 and not selected.auto_plates,"all duration schedules identical")
	check(Modes.create(&"versus_pasta").independent_local and Modes.create(&"versus_pasta").kitchen_scene_path==Arena.SCENES[8],"registered ninth independent mode")
	check(District.ARENA_STOPS.slice(0,8)==[Vector3(-8,0,0),Vector3(8,0,0),Vector3(0,0,7.4),Vector3(8,0,7.4),Vector3(-8,0,7.4),Vector3(0,0,0),Vector3(8,0,14.0),Vector3(-8,0,14.0)],"old eight flags unchanged")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	game._district=&"arena";game._show_map(false)
	await process_frame
	check(game.page.route.flags.size()==10,"ten real flags")
	for old in [6,7]:
		game.page.park(old)
		var road=game.page.route
		var sign_x:float=1 if old==6 else -1
		drive_to(road,Vector3(sign_x*4.4,0,17.2))
		drive_to(road,road.stop(8))
		check(road.target.distance_to(road.stop(8))<.4,"ninth reachable from both old spurs")
	game.page.park(8)
	game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[8],"actual map preview registry")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null,"actual pasta arena preview")
	await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"real local independent kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch or desktop controls")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.scene_file_path==Arena.SCENES[8] and kitchen.state.clean_plates==2,"same venue, finite stock")
		check(kitchen.stations.size()==22 and kitchen.state.slots[&"stove"].item==Item.POT and kitchen.state.slots[&"stove_2"].item==Item.POT and kitchen.state.slots[&"pan"].item==Item.SKILLET and kitchen.state.slots[&"pan_2"].item==Item.SKILLET,"two pots, two pans, drain in actual station set")
		measures.append([regions[1].size(),route([&"pasta",&"stove",&"tomato",&"prep",&"pan",&"plates",&"stove",&"pan",&"hatch"]),route([&"pasta",&"stove_2",&"beef",&"prep_2",&"pan_2",&"plates",&"stove_2",&"pan_2",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"hatch"])])
	check(measures[0]==measures[1] and measures[0].all(func(n):return n<100000),"actual reachable identical physical routes")
	print("PASTA FAIRNESS ",measures," stations ",kitchen.stations.size())
	await frame(dir,"ready")
	for side in 2:
		reset_room(local.kitchens[side])
		var pot:=&"stove" if side==0 else &"stove_2"
		var pan:=&"pan" if side==0 else &"pan_2"
		var otherpot:=&"stove_2" if side==0 else &"stove"
		var otherpan:=&"pan_2" if side==0 else &"pan"
		await pasta_load(0,pot,pan,&"prep",side,dir if side==0 else "")
		if side==0:await frame(dir,"cooking")
		await pasta_plate(0,pot,pan,&"plates",side,dir if side==0 else "")
		local._update_hud()
		check(kitchen.state.matching_order(DISHES[0])>=0,"real first ticket matching")
		if side==0:await frame(dir,"tomato")
		use_connected(&"hatch",1)
		check(kitchen.state.served==1,"actual tomato pasta served")
		kitchen.advance_work(maxf(0.0,26.01-kitchen.state.elapsed),{})
		await pasta_load(1,otherpot,otherpan,&"prep_2",side,"")
		await pasta_plate(1,otherpot,otherpan,&"plates",side,"")
		use_connected(&"hatch",1)
		check(kitchen.state.served==2,"actual mushroom pasta served")
		wash_both()
		if side==0:await frame(dir,"wash")
		kitchen.advance_work(maxf(0,52.01-kitchen.state.elapsed),{})
		await pasta_load(2,pot,pan,&"prep",side,"")
		await pasta_plate(2,pot,pan,&"drain",side,"")
		if side==0:await frame(dir,"beef")
		use_connected(&"hatch",1)
		check(kitchen.state.served==3 and kitchen.state.clean_plates==1,"actual beef pasta reuses washed plate")
		check(kitchen.state.food_burned==0 and kitchen.state.food_discarded==0,"no wasted food")
		print("PASTA LOCAL side ",side+1," score ",kitchen.state.score," dishes ",kitchen.state.served," elapsed/simulated ",kitchen.state.elapsed)
	check(local.kitchens[0].state.score==local.kitchens[1].state.score,"same actual score")
	for room:Kitchen in local.kitchens:room.advance_work(300-room.state.elapsed,{})
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0 and local.round_data.totals[Match.Stat.SERVED]==3 and local.round_data.totals[Match.Stat.COUNT+Match.Stat.SERVED]==3,"accelerated closing bell through actual local result, both served 3")
	await frame(dir,"result")
	# A short smoke through both genuine local key bindings after rematch.
	# Full recipe exercises above accelerated thermal time only; the
	# following action sampling runs through actual local physics.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for room in local.kitchens:
		reset_room(room)
		var cook:=kitchen.cooks[1]
		var source:=kitchen.stations[&"pasta"]
		var cell:Vector2i=approaches[&"pasta"][0]
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face(source.position-cook.position)
	await physics_frame
	local.set_physics_process(true)
	Input.action_press("use_station")
	Input.action_press("use_station_p2")
	await create_timer(.17).timeout
	Input.action_release("use_station")
	Input.action_release("use_station_p2")
	check(local.kitchens[0].state.held_item(1)==Item.PASTA and local.kitchens[1].state.held_item(1)==Item.PASTA,"both real local seat inputs collect dry pasta")
	local.set_physics_process(false)
	reset_room(local.kitchens[0])
	check(kitchen.state.held_item(1)==Item.PASTA,"real dry pasta from keyboard smoke retained for burnt pot scenario")
	use_connected(&"stove",1)
	kitchen.advance_work(kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace+.1,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"stove"].item==Item.PASTA_BURNT,"actual burnt pasta pot")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"stove")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"plate blocks burnt pot but legal rack return")
	var cook=kitchen.cooks[1]
	var station=kitchen.stations[&"stove"]
	for cell in approaches[&"stove"]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==&"stove":break
	check(kitchen.target_for(cook)==&"stove","actual burnt pot approach")
	check(kitchen.state.action_hint(1,&"stove")=="Set down your held item first","canonical illegal burnt pot cue")
	check(kitchen.try_interact_result(1,&"stove")==Kitchen.UseResult.REJECTED and kitchen.state.held_item(1)==Item.PLATE and kitchen.state.slots[&"stove"].item==Item.PASTA_BURNT and kitchen.state.clean_plates==1,"actual rejection preserves pot and plate")
	check(kitchen.state.notice_for(1)=="Set down your held item first","actual rejection notice correct")
	feedback(local,0,tr("Return clean plate"))
	await frame(dir,"burnt_pot_reject")
	use_connected(&"plates",1)
	use_connected(&"pasta",1);use_connected(&"stove_2",1);use_connected(&"plates",1)
	check(kitchen.state.slots[&"stove_2"].item==Item.PASTA_RAW,"real other pot still heating")
	feedback(local,0,tr("Use your plate to finish the dish"))
	kitchen.advance_work(kitchen.state.rules.boil_time+.01,{})
	check(kitchen.state.slots[&"stove_2"].item==Item.PASTA_READY and kitchen.state.can_use(1,&"stove_2"),"actual other ready pot accepts clean plate")
	feedback(local,0,tr("Use your plate to finish the dish"))
	use_connected(&"plates",1);use_connected(&"stove",1);use_connected(&"waste",1);use_connected(&"stove",1)
	check(kitchen.state.slots[&"stove"].item==Item.POT and kitchen.state.clean_plates==2 and kitchen.state.held_item(1)==Item.EMPTY,"actual burnt pot discarded and returned, finite inventory conserved")
	# Real input leaves a third dry portion in hand while both pots are busy.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	use_connected(&"pasta",1);use_connected(&"stove",1)
	use_connected(&"pasta",1);use_connected(&"stove_2",1)
	use_connected(&"pasta",1)
	check(kitchen.state.held_item(1)==Item.PASTA and not kitchen.state.can_use(1,&"stove") and not kitchen.state.can_use(1,&"stove_2"),"both actual pots block third dry portion")
	check(kitchen.state.resolve_hand(1,&"bench")==State.HandAction.SURFACE_PLACE,"real legal dry pasta staging")
	touch_usable(0,&"bench")
	feedback(local,0,tr("Stage item · free hands"))
	await frame(dir,"blocked_pasta")
	use_connected(&"bench",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"bench"].item==Item.PASTA,"actual staged dry pasta preserved")
	kitchen.advance_work(kitchen.state.rules.boil_time+.01,{})
	use_connected(&"plates",1);use_connected(&"stove",1)
	use_connected(&"bench_2",1)
	use_connected(&"bench",1)
	check(kitchen.state.held_item(1)==Item.PASTA and kitchen.state.can_use(1,&"stove"),"one actual pot now free")
	feedback(local,0,tr("Boil pasta"))
	await frame(dir,"available_pot")
	use_connected(&"stove",1)
	check(kitchen.state.slots[&"stove"].item==Item.PASTA_RAW and kitchen.state.slots[&"bench"].item==Item.EMPTY,"same staged dry portion now cooking")
	game.queue_free();await process_frame
	print("PASTA ARENA LOCAL ",checks," checks ",failures," failures (accelerated thermal and closing-bell time)")
	quit(int(failures>0))
