extends "res://tests/arena1_prep_recovery_view.gd"
## Two real race kitchens: do not let a nearly expired unprepared order hide
## an already cooked legal meal, but preserve genuine early-deadline rescue.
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
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"formal independent split entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==30 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==2 and kitchen.state.rules.ticket_lifetime==32,"unchanged race station and order rules")
		check(route_steps(&"fish")==12 and route_steps(&"shrimp")==10,"unchanged actual capsule routes")
	# The first fish is objectively not prepared, and only one second remains.
	# The shrimp is ready beside a hatch and actually has its own live ticket.
	reset_room(local.kitchens[0])
	plate(&"shrimp",&"prep_3");stage(&"work_11",Item.SHRIMP_PLATE)
	kitchen.advance_work(maxf(0,31.01-kitchen.state.elapsed),{})
	check(kitchen.state.orders[0].recipe.components==State.Recipe.FISH and kitchen.state.orders[0].expires_at-kitchen.state.elapsed<1.0,"actual unprepared fish has under one second")
	check(kitchen.state.clean_plates==1 and kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.matching_order(Item.SHRIMP_PLATE)==1,"actual later legal shrimp and spare clean rack plate")
	check(not kitchen.state.slots.values().any(func(slot):return slot.item in [Item.FISH,Item.CUT_FISH,Item.FISH_PLATE]),"no fish preparation to rescue")
	usable(0,&"work_11")
	cue(0,tr("Take staged %s")%tr("Shrimp sashimi"),true)
	await frame(dir,"ready_later")
	TranslationServer.set_locale("en");await process_frame
	cue(0,tr("Take staged %s")%tr("Shrimp sashimi"),true);await frame(dir,"ready_later_en")
	TranslationServer.set_locale("zh_CN")
	take(&"work_11",Item.SHRIMP_PLATE);use_connected(&"hatch_2",1)
	check(kitchen.state.served==1 and kitchen.state.score==100 and kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"actual ready shrimp served, no loss of food or plate")
	kitchen.advance_work(1.05,{})
	check(kitchen.state.missed==1 and kitchen.state.streak==0,"unchanged natural cancellation for expired fish")
	await frame(dir,"served")
	# On the rival kitchen, the older fish is already sliced and a real plate
	# is available. The existing policy continues to rescue the earlier order.
	reset_room(local.kitchens[1])
	plate(&"shrimp",&"prep_3");stage(&"work_11",Item.SHRIMP_PLATE)
	prep_left(&"fish",&"prep",kitchen.state.rules.chop_time)
	kitchen.advance_work(maxf(0,24.5-kitchen.state.elapsed),{})
	check(kitchen.state.clean_plates==1 and kitchen.state.slots[&"prep"].item==Item.CUT_FISH,"older prepared fish and actual rack plate")
	cue(1,tr("Take sliced fish"),true);usable(1,&"prep");await frame(dir,"rescue_older")
	use_connected(&"prep",1);use_connected(&"plates",1);use_connected(&"hatch",1)
	staged_text(local,1,"Shrimp sashimi")
	take(&"work_11",Item.SHRIMP_PLATE);use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.clean_plates==2 and kitchen.state.missed==0 and kitchen.state.food_discarded==0,"both actual earlier and later dishes served")
	print("ARENA1 DEADLINE CHOICE ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
