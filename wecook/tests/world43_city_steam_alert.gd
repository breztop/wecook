extends "res://tests/world43_city_pipeline.gd"
func point_alert(steam:StringName,want:bool)->void:
	kitchen.refresh_world();active_game._refresh_hud()
	var pad=active_game.touch
	var screen:=kitchen.camera.unproject_position(kitchen.stations[steam].item_view.global_position)
	var slot:State.Slot=kitchen.state.slots[steam]
	var left:=kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer
	print("CITY STEAM ALERT ",steam," item ",slot.item," left ",left," screen ",screen," size ",pad.size," danger ",pad.danger)
	check(pad.danger.is_equal_approx(screen) if want else pad.danger==Vector2.ZERO,"actual directional alert "+str(want))
func west_view()->void:
	park_actor(1,Vector3(-5.9,.025,-1.18))
	kitchen.set_view(1);kitchen.set_zoom(0)
	await process_frame
	check(is_instance_valid(active_game.touch),"actual game mobile pad")
func _run()->void:
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args();directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(39));active_game._select_level(39);active_game._start_shift(true);kitchen=active_game.kitchen
	await city_setup(true)
	bun_prep(1,&"proof1");city_shape(0,1,2,&"proof1",&"steam")
	var slot:State.Slot=kitchen.state.slots[&"steam"]
	await west_view()
	var screen:=kitchen.camera.unproject_position(kitchen.stations[&"steam"].item_view.global_position)
	check(not Rect2(Vector2(12,106),active_game.touch.size-Vector2(24,200)).has_point(screen),"actual eastern steamer outside close west view")
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	check(slot.item==Item.HOT_GREEN_BAO,"actual green bao hot")
	kitchen.advance_work(kitchen.state.rules.steam_time+kitchen.state.rules.burn_grace-slot.timer-3.55,{})
	point_alert(&"steam",false)
	kitchen.advance_work(1.05,{})
	check(slot.item==Item.HOT_GREEN_BAO and kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer>0 and kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer<=3,"actual hot within three seconds")
	point_alert(&"steam",true);await snap("offscreen_hot")
	kitchen.set_view(0);kitchen.set_zoom(3);await process_frame
	point_alert(&"steam",false);await snap("overview_hot")
	kitchen.set_view(1);kitchen.set_zoom(0);await process_frame
	kitchen.advance_work(2.6,{})
	check(slot.item==Item.BAO_BURNT and kitchen.state.food_burned==1,"actual no rescue burns once at original deadline")
	point_alert(&"steam",false);await snap("burnt_no_alert")
	route_use(&"steam",2);check(kitchen.state.held_item(2)==Item.BAO_BURNT,"actual burnt bun removable")
	route_use(&"waste",2);check(kitchen.state.held_item(2)==Item.EMPTY and slot.item==Item.EMPTY,"actual burnt bun discarded, steamer freed")
	bun_prep(1,&"proof2");city_shape(2,1,2,&"proof2",&"steam_2")
	route_use(&"plates",2);check(kitchen.state.clean_plates==3,"actual rescue chef finite plate held")
	check(face_actual(&"steam_2",2),"actual near second steamer with plate")
	await west_view()
	var second:State.Slot=kitchen.state.slots[&"steam_2"]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time+kitchen.state.rules.burn_grace-second.timer-2.5),{})
	check(second.item==Item.HOT_SHRIMP_BAO,"actual second hot shrimp bun")
	point_alert(&"steam_2",true)
	check(kitchen.try_interact(2,&"steam_2") and kitchen.state.held_item(2)==Item.SHRIMP_BAO_DISH,"actual teammate saves hot bun before expiry")
	point_alert(&"steam_2",false);await snap("rescued_no_alert")
	while kitchen.state.matching_order(Item.SHRIMP_BAO_DISH)<0 and kitchen.state.elapsed<265:kitchen.advance_work(.25,{})
	route_use(&"hatch",2);check(kitchen.state.served==1 and kitchen.state.food_burned==1 and kitchen.state.clean_plates==4,"actual rescue dish served, plate returned")
	print("CITY STEAM ALERT COMPLETE ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
