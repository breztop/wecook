extends "res://tests/arena1_staging_view.gd"
var local
var baseline:=false
func cue(side:int,token:String,urgent:=false)->void:
	if not baseline:status(local,side,token,urgent)
	else:
		local._update_hud()
		var label:Label=local.huds[side].bottom.get_node("Feedback/Coach")
		print("BASELINE CUE ",token," => ",label.text.replace("\n"," | "))
		check(label.text.contains(token),"missing desired real action "+token)
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	if is_instance_valid(local):
		for i in local.kitchens.size():local._frame_side(i)
		local._update_hud()
	await snap(dir,name)
func usable(side:int,id:StringName)->void:
	check(reach_id(id),"actual reachable target "+str(id))
	if local.pads.is_empty():return
	kitchen.focused[1]=id;local.pads[side].update_actions(kitchen,1)
	check(local.pads[side].available and kitchen.state.can_use(1,id),"actual legal touch at advised station")
func blank(id:StringName)->void:
	use_connected(&"plates",1);use_connected(id,1)
	check(kitchen.state.slots[id].item==Item.PLATE and kitchen.state.held_item(1)==Item.EMPTY,"actual clean plate staged, not in rack")
func prep_left(stock:StringName,board:StringName,work:float)->void:
	use_connected(stock,1);use_connected(board,1,work)
	check(kitchen.state.held_item(1)==Item.EMPTY,"actual ingredient left on board")
# Minimum connected .59m capsule-cell travel for a fixed legal station
# sequence, preserving the same start/end stations across the comparison.
func sequence_steps(ids:Array)->int:
	var current:Dictionary={}
	for cell in approaches[ids[0]]:current[cell]=0
	for id in ids.slice(1):
		var d:=distances(current,regions[1]);current={}
		for cell in approaches[id]:
			if d.has(cell):current[cell]=d[cell]
		if current.is_empty():return 100000
	return current.values().min()
func measure_feedback(label:String)->void:
	var presenter:=Presenter.new()
	var start:=Time.get_ticks_usec()
	for i in 5000:presenter.race_sashimi_status(kitchen.state,1)
	var total:=Time.get_ticks_usec()-start
	print("SASHIMI PERF ",label," 5000 HUD reads us=",total," per_us=",float(total)/5000.0," static_MiB=",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576)
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(0);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[0],"formal first arena preview")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"formal independent split entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch or desktop input")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==30 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==2 and kitchen.state.rules.ticket_lifetime==32 and kitchen.state.rules.order_schedule.size()==37,"same 30 stations and two automatic plates")
		var direct:=sequence_steps([&"prep",&"work_8",&"prep",&"hatch"])
		var detour:=sequence_steps([&"prep",&"work_8",&"plates",&"prep",&"plates",&"hatch"])
		var direct_shrimp:=sequence_steps([&"prep_3",&"work_11",&"hatch_2"])
		var detour_shrimp:=sequence_steps([&"prep_3",&"work_7",&"work_11",&"plates",&"work_7",&"plates",&"hatch_2"])
		check(direct<detour and direct_shrimp<detour_shrimp,"actual recovery paths avoid rack detour")
		measures.append([regions[1].size(),route_steps(&"fish"),route_steps(&"shrimp"),direct,detour,direct_shrimp,detour_shrimp])
	check(measures[0]==measures[1] and measures[0][1]==12 and measures[0][2]==10,"unchanged physically fair routes")
	print("SASHIMI PREP actual cells/routes ",measures)
	reset_room(local.kitchens[0])
	# Exhaust rack using two perfectly clean plates on marked worktops;
	# an actual finished cut fish remains on the board. Never discard food.
	blank(&"work_8");blank(&"work_11")
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time)
	check(kitchen.state.clean_plates==0 and kitchen.state.slots[&"prep"].item==Item.CUT_FISH and not kitchen.state.can_use(1,&"plates"),"real rack exhausted but two valid staged blanks and cut fish available")
	cue(0,tr("Take staged clean plate"));usable(0,&"work_8")
	measure_feedback("staged_blank")
	await frame(dir,"blank_rack")
	TranslationServer.set_locale("en");await process_frame
	cue(0,tr("Take staged clean plate"));await frame(dir,"blank_en")
	TranslationServer.set_locale("zh_CN");await process_frame
	use_connected(&"work_8",1)
	check(kitchen.state.resolve_hand_plan(1,&"prep").x==State.HandAction.COMBINE and kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND,"actual legal plate-on-cut-board plan")
	cue(0,tr("Plate sliced fish"));usable(0,&"prep")
	await frame(dir,"plate_board")
	use_connected(&"prep",1);check(kitchen.state.held_item(1)==Item.FISH_PLATE and kitchen.state.slots[&"prep"].item==Item.EMPTY,"actual plated fish without rack")
	use_connected(&"hatch",1)
	kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
	blank(&"work_8")
	chop(&"shrimp",&"prep_3",1)
	check(kitchen.state.clean_plates==0 and kitchen.state.resolve_hand_plan(1,&"work_11").y==State.FoodOp.COMBINE_SURFACE,"actual held sliced shrimp can complete clean plate on counter despite empty rack")
	cue(0,tr("Use staged clean plate"));usable(0,&"work_11")
	measure_feedback("held_cut")
	await frame(dir,"combine_counter")
	TranslationServer.set_locale("en");await process_frame
	cue(0,tr("Use staged clean plate"));await frame(dir,"combine_en")
	TranslationServer.set_locale("zh_CN");await process_frame
	use_connected(&"work_11",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.slots[&"work_11"].item==Item.SHRIMP_PLATE,"actual seafood plated directly on worktop")
	staged_text(local,0,"Shrimp sashimi")
	use_connected(&"work_11",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.food_discarded==0 and kitchen.state.clean_plates==1,"two authentic dishes no waste, one spare plate stays staged")
	use_connected(&"work_8",1);use_connected(&"plates",1)
	check(kitchen.state.clean_plates==2,"actual both clean plates restored")
	await frame(dir,"score")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2,"independent rival")
	# The rival has an actual half-cut fish on a board, and then uses the
	# finished cut directly. A held empty plate must also be safely staged.
	reset_room(local.kitchens[1])
	use_connected(&"plates",1)
	cue(1,tr("Stage empty plate"));use_connected(&"work_8",1)
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time*.5)
	check(kitchen.state.slots[&"prep"].item==Item.FISH and kitchen.state.slots[&"prep"].timer>0 and kitchen.state.resolve_hand(1,&"prep")==State.HandAction.HOLD,"real partially worked raw fish")
	cue(1,tr("Finish slicing fish"));usable(1,&"prep");await frame(dir,"partial")
	use_connected(&"prep",1,kitchen.state.rules.chop_time*.5+.01)
	check(kitchen.state.slots[&"prep"].item==Item.CUT_FISH,"actual partial work finished")
	cue(1,tr("Take sliced fish"));usable(1,&"prep");await frame(dir,"take_cut")
	use_connected(&"prep",1)
	cue(1,tr("Use staged clean plate"))
	use_connected(&"work_8",1);use_connected(&"work_8",1);use_connected(&"hatch",1)
	check(kitchen.state.score==100 and kitchen.state.food_discarded==0,"real partly cut fish recovered and served")
	# Real urgency: later shrimp is ready, older fish is sliced, rack is
	# empty, but one physical clean staged plate can save the oldest order.
	local.restart();local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	plate(&"shrimp",&"prep_3");stage(&"work_11",Item.SHRIMP_PLATE)
	blank(&"work_8")
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time)
	kitchen.advance_work(maxf(0,24.5-kitchen.state.elapsed),{})
	check(kitchen.state.clean_plates==0 and kitchen.state.orders[0].expires_at-kitchen.state.elapsed<8 and kitchen.state.matching_order(Item.SHRIMP_PLATE)==1,"actual later dish and early cut fish with no rack plate")
	cue(0,tr("Take staged clean plate"),true);await frame(dir,"urgent_blank")
	use_connected(&"work_8",1)
	check(kitchen.state.resolve_hand(1,&"work_11")==State.HandAction.PLATE_SWAP and kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND,"actual competing legal later swap and earlier plate")
	cue(0,tr("Plate sliced fish"),true)
	TranslationServer.set_locale("en");await process_frame;cue(0,tr("Plate sliced fish"),true);await frame(dir,"urgent_en");TranslationServer.set_locale("zh_CN");await process_frame
	use_connected(&"prep",1);use_connected(&"hatch",1)
	staged_text(local,0,"Shrimp sashimi")
	use_connected(&"work_11",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.missed==0 and kitchen.state.food_discarded==0 and kitchen.state.clean_plates==2,"older ticket saved without recooking, discarded food or lost plate")
	await frame(dir,"saved")
	# A cut shrimp with no live shrimp ticket is not a reason to consume
	# a scarce blank plate while the actual first fish ticket is waiting.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[1]);blank(&"work_8")
	chop(&"shrimp",&"prep_3",1)
	check(kitchen.state.orders.size()==1 and kitchen.state.matching_order(Item.SHRIMP_PLATE)<0 and kitchen.state.resolve_hand_plan(1,&"work_8").y==State.FoodOp.COMBINE_SURFACE,"actual premature cut can plate but should not occupy blank")
	cue(1,tr("No matching order · stage it"));await frame(dir,"premature_cut")
	use_connected(&"work_11",1)
	check(kitchen.state.slots[&"work_11"].item==Item.CUT_SHRIMP and kitchen.state.slots[&"work_8"].item==Item.PLATE and kitchen.state.clean_plates==1,"actual cut and spare plate safely staged separately")
	# Reproduce the long real LAN trial's >40s second delivery in the
	# same actual kitchen: verify the unmodified expiry/penalty/streak.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0]);plate(&"fish",&"prep");use_connected(&"hatch",1)
	kitchen.advance_work(maxf(0,40.1-kitchen.state.elapsed),{})
	check(kitchen.state.missed==1 and kitchen.state.late_deductions==15 and kitchen.state.streak==0 and kitchen.state.score==85,"actual first shrimp ticket expired, 15 penalty and streak reset")
	plate(&"shrimp",&"prep_3");use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.missed==1 and kitchen.state.late_deductions==15 and kitchen.state.streak==1 and kitchen.state.score==185,"actual later shrimp served after expiry at 185, no rule relaxation")
	print("SASHIMI EXPIRY actual score=",kitchen.state.score," missed=",kitchen.state.missed," penalty=",kitchen.state.late_deductions," streak=",kitchen.state.streak)
	print("ARENA1 PREP RECOVERY ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
