extends "res://tests/arena1_prep_recovery_view.gd"

func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	for side in local.kitchens.size():
		var hud=local.huds[side];var panel:Control=hud.bottom.get_node("Feedback")
		if panel.visible:check(not panel.get_global_rect().intersects(hud.players[0].get_global_rect()),"postdraw hand and feedback clear")
	print("SASHIMI COVER RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func button(side:int,id:StringName,title:String)->void:
	check(kitchen.state.can_use(1,id) and kitchen.state.touch_action_label(1,id)==title,"actual canonical sashimi verb "+title)
	if local.pads.is_empty():return
	usable(side,id)
	var pad:Control=local.pads[side]
	check(pad._button_title(&"use_station")==tr(title),"actual visible sashimi button "+title)
	check(pad.get_theme_default_font().get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"real touch title fits")
func fish_tickets()->int:
	return kitchen.state.orders.filter(func(ticket):return ticket.recipe.components==State.Recipe.FISH).size()
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if "--english" in args:
		TranslationServer.set_locale("en")
		check(TranslationServer.get_locale().begins_with("en") and tr("Serve the finished dish")=="Serve the finished dish","actual English locale")
	game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(0);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[0],"formal first flag unchanged")
	game.page.preview.render_now();await snap(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual independent split")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==30 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==2 and kitchen.state.rules.ticket_lifetime==32,"unchanged 30 stations and 2 auto plates")
		measures.append([regions[1].size(),route_steps(&"fish"),route_steps(&"shrimp")])
	check(measures[0]==measures[1] and measures[0][1]==12 and measures[0][2]==10,"unchanged mirrored actual routes")
	print("SASHIMI COVER FAIRNESS ",measures)
	# First side: a single actual fish ticket already has a complete dish.
	# Another cut must be staged separately, not claim the remaining plate.
	reset_room(local.kitchens[0])
	plate(&"fish",&"prep");stage(&"work_8",Item.FISH_PLATE)
	chop(&"fish",&"prep",1)
	check(fish_tickets()==1 and kitchen.state.held_item(1)==Item.CUT_FISH and kitchen.state.clean_plates==1 and kitchen.state.slots[&"work_8"].item==Item.FISH_PLATE,"only live fish ticket already covered")
	cue(0,tr("Order covered · stage cut"));usable(0,&"work_7");await picture(dir,"covered")
	use_connected(&"work_7",1)
	check(kitchen.state.slots[&"work_7"].item==Item.CUT_FISH and kitchen.state.clean_plates==1,"actual reserved cut and one remaining plate")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"work_8")==State.HandAction.PLATE_SWAP,"actual legal blank exchange")
	button(0,&"work_8","Swap");await picture(dir,"swap")
	use_connected(&"work_8",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==100 and kitchen.state.slots[&"work_8"].item==Item.PLATE,"served original fish and retained actual exchanged blank")
	# Actual second fish ticket later arrives, while shrimp is older.
	kitchen.advance_work(maxf(0,16.01-kitchen.state.elapsed),{})
	check(fish_tickets()==1 and kitchen.state.orders[0].recipe.components==State.Recipe.SHRIMP,"new exact fish order after older shrimp")
	use_connected(&"work_7",1)
	check(kitchen.state.resolve_hand_plan(1,&"work_8").y==State.FoodOp.COMBINE_SURFACE,"actual cut onto staged clean blank")
	cue(0,tr("Use staged clean plate"));button(0,&"work_8","Plate");await picture(dir,"counter")
	use_connected(&"work_8",1);use_connected(&"work_8",1)
	use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"same reserved cut served later, two plates restored")
	# Second side: live shrimp is the second ticket; fish still oldest.
	reset_room(local.kitchens[1]);kitchen.advance_work(8.01,{})
	chop(&"shrimp",&"prep_3",1)
	check(kitchen.state.orders[0].recipe.components==State.Recipe.FISH and kitchen.state.matching_order(Item.SHRIMP_PLATE)==1 and kitchen.state.clean_plates==2 and kitchen.state.held_item(1)==Item.CUT_SHRIMP,"actual later requested cut, clean rack")
	cue(1,tr("Plate sliced shrimp"));button(1,&"plates","Plate");await picture(dir,"later_cut")
	use_connected(&"plates",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==1 and kitchen.state.score==100,"later legal shrimp served")
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time)
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND,"actual plate on cut fish board")
	cue(1,tr("Plate sliced fish"));button(1,&"prep","Plate");await picture(dir,"board")
	use_connected(&"prep",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"actual both legal recipes and preserved automatic plates")
	await picture(dir,"score")
	# Genuine two same-kind tickets: one finished plate is NOT enough;
	# the second actual cut should still be plated without discarding it.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	plate(&"fish",&"prep");stage(&"work_8",Item.FISH_PLATE)
	chop(&"fish",&"prep",1)
	kitchen.advance_work(maxf(0,16.01-kitchen.state.elapsed),{})
	check(fish_tickets()==2 and kitchen.state.clean_plates==1 and kitchen.state.slots[&"work_8"].item==Item.FISH_PLATE,"two live same-species tickets one covered")
	cue(0,tr("Plate sliced fish"));button(0,&"plates","Plate");await picture(dir,"two_needed")
	use_connected(&"plates",1);check(kitchen.state.held_item(1)==Item.FISH_PLATE,"second genuine required dish")
	use_connected(&"hatch",1);use_connected(&"work_8",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.clean_plates==2,"both same-species actual live tickets served")
	# A real later shrimp is already sliced, but the oldest fish has no
	# prepared ingredient. The held blank has a legal matching combine.
	# Do not tell players to stage their plate and walk away from that food.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	prep_left(&"shrimp",&"prep_3",kitchen.state.rules.chop_time)
	use_connected(&"plates",1)
	check(kitchen.state.matching_order(Item.SHRIMP_PLATE)<0 and kitchen.state.resolve_hand_plan(1,&"prep_3").y==State.FoodOp.COMBINE_HAND,"real prepared nonmatching shrimp and legal plate combine")
	cue(0,tr("Stage empty plate"))
	kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
	check(kitchen.state.orders[0].recipe.components==State.Recipe.FISH and kitchen.state.matching_order(Item.SHRIMP_PLATE)==1 and kitchen.state.held_item(1)==Item.PLATE and kitchen.state.resolve_hand_plan(1,&"prep_3").y==State.FoodOp.COMBINE_HAND,"real later matching cut with held plate, first fish still older")
	cue(0,tr("Plate sliced shrimp"));button(0,&"prep_3","Plate")
	await picture(dir,"later_prepared_plate")
	use_connected(&"prep_3",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==1 and kitchen.state.score==100 and kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"actual later shrimp served and automatic plates conserved")
	# Same legal operation on the other side, but the oldest fish can also
	# be plated. The new hint must preserve its original priority.
	reset_room(local.kitchens[1])
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time)
	prep_left(&"shrimp",&"prep_3",kitchen.state.rules.chop_time)
	kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
	use_connected(&"plates",1)
	check(kitchen.state.matching_order(Item.FISH_PLATE)==0 and kitchen.state.matching_order(Item.SHRIMP_PLATE)==1 and kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND and kitchen.state.resolve_hand_plan(1,&"prep_3").y==State.FoodOp.COMBINE_HAND,"both actual cuts and live orders; older legal fish still preferred")
	cue(1,tr("Plate sliced fish"));button(1,&"prep","Plate");await picture(dir,"older_prepared_plate")
	use_connected(&"prep",1);use_connected(&"hatch",1)
	use_connected(&"plates",1);cue(1,tr("Plate sliced shrimp"))
	use_connected(&"prep_3",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.clean_plates==2,"actual both older and later dishes served")
	print("SASHIMI COVER ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
