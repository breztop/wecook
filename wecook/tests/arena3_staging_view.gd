extends "res://tests/arena3_heat_view.gd"
const Presenter:=preload("res://ui/kitchen_presenter.gd")
var local
func feedback(side:int,token:String)->void:
	local._update_hud()
	check_plate_panel(local,side,token)
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	if is_instance_valid(local):
		for i in local.kitchens.size():local._frame_side(i)
		local._update_hud()
	await snap(dir,name)
func reset_room(room:Kitchen)->void:
	kitchen=room;kitchen.set_physics_process(false);kitchen.set_shift_paused(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable "+String(id))
func route(ids:Array)->int:
	var current:Dictionary={}
	for c in approaches[ids[0]]:current[c]=0
	for id in ids.slice(1):
		var d:=distances(current,regions[1]);current={}
		for c in approaches[id]:
			if d.has(c):current[c]=d[c]
		if current.is_empty():return 100000
	return current.values().min()
func touch_ready(side:int,id:StringName)->void:
	if local.pads.is_empty():return
	var station=kitchen.stations[id]
	var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id
			local.pads[side].update_actions(kitchen,1)
			check(local.pads[side].available==kitchen.state.can_use(1,id),"actual touch readiness agrees with shared hand plan")
			return
	check(false,"actual station focus")
func start_rice(id:StringName)->void:
	use_connected(&"rice",1);use_connected(id,1)
	check(kitchen.state.slots[id].item==Item.POT_RAW,"actual pot loaded")
func hot(id:StringName)->void:
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[id].timer)+.02,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[id].item==Item.POT_READY,"actual hot pot")
func fish_plate()->void:
	chop(&"fish",&"prep",1);use_connected(&"drain" if kitchen.state.drained_plates else &"plates",1)
	check(kitchen.state.held_item(1)==Item.FISH_PLATE,"actual fish on plate")
func sushi_base()->void:
	fish_plate();use_connected(&"nori",1)
	check(kitchen.state.held_item(1)==Item.FISH_NORI,"actual fish-nori half dish")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(2);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[2],"formal third arena map preview")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual separate two kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual desktop/touch controls")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==28 and kitchen.state.clean_plates==2 and kitchen.state.rules.ticket_lifetime==48 and kitchen.state.rules.order_schedule.size()==21,"same real finite-plate race")
		check(kitchen.get_node("World/Stations/Work2/StageBand") is MeshInstance3D and kitchen.get_node("World/Stations/Work4/StageBand") is MeshInstance3D,"actual visible pot/half-plate staging markers")
		measures.append([regions[1].size(),route([&"fish",&"prep",&"plates",&"hatch"]),route([&"rice",&"stove",&"fish",&"prep",&"plates",&"nori",&"stove",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"fish"]),route([&"stove",&"work_2"]),route([&"stove",&"work_3"]),route([&"work_4",&"work_2",&"hatch"])])
	check(measures[0]==measures[1] and measures[0][1]==8 and measures[0][2]==18 and measures[0][3]==10,"actual unchanged equal fish/sushi/wash route")
	check(measures[0][4]<measures[0][5],"existing north backup stage shorter than far south counter")
	print("ARENA3 STAGED actual cells/routes ",measures)
	# Start rice first; the other plate makes a genuine fish sashimi
	# while rice boils. Plate two holds raw half sushi before release.
	reset_room(local.kitchens[0])
	start_rice(&"stove")
	fish_plate();use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==100 and kitchen.state.slots[&"stove"].item==Item.POT_RAW,"real simultaneous cooking/sashimi")
	sushi_base();use_connected(&"work_4",1)
	check(kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==1 and kitchen.state.slots[&"work_4"].item==Item.FISH_NORI,"one dirty plate and other genuine half dish")
	hot(&"stove")
	use_connected(&"stove",1)
	check(kitchen.state.held_item(1)==Item.POT_READY and kitchen.state.resolve_hand_plan(1,&"work_4").y==State.FoodOp.COMBINE_SURFACE,"held hot pot can directly complete staged half plate")
	feedback(0,tr("Pour rice into staged plate"))
	await frame(dir,"pour")
	# Alternative: park the rice off heat, then recover the exact half
	# dish on its existing plate instead of washing for a duplicate.
	use_connected(&"work_2",1)
	var timer_saved:float=kitchen.state.slots[&"work_2"].timer
	kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{});kitchen.refresh_world()
	check(kitchen.state.slots[&"work_2"].item==Item.POT_READY and is_equal_approx(kitchen.state.slots[&"work_2"].timer,timer_saved),"real saved rice does not heat on counter")
	feedback(0,tr("Take staged sushi base"))
	touch_ready(0,&"work_4")
	await frame(dir,"partial")
	use_connected(&"work_4",1)
	check(kitchen.state.resolve_hand(1,&"work_2")==State.HandAction.COMBINE,"actual saved pot accepts fish-nori plate")
	feedback(0,tr("Add rice from staged pot"))
	touch_ready(0,&"work_2")
	await frame(dir,"rice")
	TranslationServer.set_locale("en");feedback(0,tr("Add rice from staged pot"));await frame(dir,"english");TranslationServer.set_locale("zh_CN")
	use_connected(&"work_2",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL and kitchen.state.slots[&"work_2"].item==Item.POT,"real saved-rice combine keeps empty pot")
	use_connected(&"work_4",1)
	feedback(0,tr("Take staged %s")%tr("Fish sushi"))
	await frame(dir,"ready_plate")
	use_connected(&"work_4",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"both real dishes and both plates genuinely exhausted")
	feedback(0,tr("Collect dirty plates at the return"))
	# Washing still wins when no complete plate can be retrieved.
	start_rice(&"stove_2");hot(&"stove_2");use_connected(&"stove_2",1);use_connected(&"work_4",1)
	feedback(0,tr("Collect dirty plates at the return"))
	use_connected(&"returns",1);feedback(0,tr("Bring dirty plates to the sink"))
	use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"actual washed two plates")
	feedback(0,tr("Take a plate beside the sink"))
	await frame(dir,"wash")
	use_connected(&"drain",1);feedback(0,tr("Add rice from staged pot"))
	# Empty pot can still be returned after saving a half dish.
	use_connected(&"work_5",1)
	use_connected(&"work_2",1);feedback(0,tr("Return the empty pot"))
	use_connected(&"stove",1)
	check(kitchen.state.slots[&"stove"].item==Item.POT,"physical first empty pot returned")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2 and local.kitchens[1].state.slots[&"stove"].item==Item.POT,"rival untouched")
	# Second kitchen: use direct surface combination from held rice,
	# recover the completed staged dish when its exact order releases,
	# and exchange a real clean plate without increasing stock.
	reset_room(local.kitchens[1])
	start_rice(&"stove")
	sushi_base();use_connected(&"work_4",1)
	hot(&"stove");use_connected(&"stove",1)
	feedback(1,tr("Pour rice into staged plate"))
	use_connected(&"work_4",1)
	check(kitchen.state.held_item(1)==Item.POT and kitchen.state.slots[&"work_4"].item==Item.FISH_ROLL,"actual surface pour completes the existing plate")
	feedback(1,tr("Return the empty pot"))
	use_connected(&"work_2",1)
	check(kitchen.state.clean_plates==1 and kitchen.state.slots[&"stove"].item==Item.EMPTY,"empty cookware safe on counter, one clean plate available")
	feedback(1,tr("Return pot from counter"))
	await frame(dir,"empty_pot")
	use_connected(&"work_2",1);use_connected(&"stove",1)
	check(kitchen.state.matching_order(Item.FISH_ROLL)<0,"ahead sushi still has no corresponding order")
	kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{})
	feedback(1,tr("Take staged %s")%tr("Fish sushi"))
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"work_4")==State.HandAction.PLATE_SWAP,"actual plate exchange plan")
	feedback(1,tr("Take staged %s")%tr("Fish sushi"))
	use_connected(&"work_4",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL and kitchen.state.slots[&"work_4"].item==Item.PLATE,"remaining empty plate physically retained")
	use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==140,"actual sushi order served from staged plate")
	use_connected(&"work_4",1)
	use_connected(&"work_2",1)
	chop(&"fish",&"prep",1);use_connected(&"work_2",1);use_connected(&"work_2",1)
	check(kitchen.state.held_item(1)==Item.FISH_PLATE,"same real empty plate reused")
	use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.awaiting_pickup==2,"equal two real dishes in reverse workflow")
	await frame(dir,"score")
	var empty_work:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty_work)
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"equal settlement independent")
	local.restart()
	check(local.kitchens[0].state.clean_plates==2 and local.kitchens[1].state.clean_plates==2 and local.kitchens[0].state.slots[&"work_2"].item==Item.EMPTY,"actual rematch resets staged inventory")
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	start_rice(&"stove");hot(&"stove");use_connected(&"stove",1);use_connected(&"work_2",1)
	var safe_timer:float=kitchen.state.slots[&"work_2"].timer
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace+1-kitchen.state.elapsed),{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"work_2"].item==Item.POT_READY and is_equal_approx(safe_timer,kitchen.state.slots[&"work_2"].timer) and kitchen.state.food_burned==0,"saved rice stays usable beyond actual hot deadline")
	feedback(0,tr("Take plate for saved rice"))
	await frame(dir,"saved_stock")
	use_connected(&"plates",1)
	feedback(0,tr("Add rice from staged pot"))
	use_connected(&"work_2",1)
	check(kitchen.state.held_item(1)==Item.RICE_PLATE and kitchen.state.slots[&"work_2"].item==Item.POT,"real stored rice recovered rather than cooking new")
	print("ARENA3 STAGING ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
