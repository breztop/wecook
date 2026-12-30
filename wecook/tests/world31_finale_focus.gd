extends "res://tests/world24_harbor_flow.gd"
var baseline:=false
func capture(name:String,overview:=false)->void:
	if directory.is_empty():return
	kitchen.set_view(0 if overview else 1);kitchen.set_zoom(3.0 if overview else 0.0)
	kitchen.camera.position=kitchen._overview if overview else kitchen._camera_target()
	active_game._refresh_hud();await snap(name)
	print("FINALE RENDER ",name," draw ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(27));active_game._select_level(27);active_game._start_shift(true);kitchen=active_game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(27)==30 and kitchen.state.rules.duration==600 and kitchen.state.rules.plate_stock==6 and not kitchen.state.rules.auto_plates and kitchen.state.rules.order_schedule.size()==34 and kitchen.state.rules.recipes.size()==14,"actual display31 original rules")
	active_game._refresh_hud()
	var title_label:Label=active_game.hud.get_node("Layout/Top/LevelBadge/Shift")
	check(title_label.text==("Seafood Finale" if baseline else "海鲜盛宴"),"actual localized HUD title")
	if not baseline:
		for ch in title_label.text:check(title_label.get_theme_font("font").has_char(ch.unicode_at(0)),"actual title glyph "+ch)
	var st=kitchen.stations[&"beachcraba"]
	var cook=kitchen.cooks[1]
	cook.position=Vector3(-12.98,.025,-6.38);cook.face(Vector3.FORWARD)
	check(kitchen.target_for(cook)==&"beachcraba","actual catch target")
	kitchen.focused[1]=kitchen.target_for(cook);kitchen.refresh_world()
	if not baseline:
		check(st.selection.visible and not st.warning_label.visible,"live ring before warning")
		var color:Color=st.selection.material_override.albedo_color
		check(color.g>color.r and color.g>color.b and color.a<.99,"existing thin player-colored marker")
	await capture("dry_focus")
	await capture("dry_overview",true)
	kitchen.advance_work(175.1,{});kitchen.refresh_world()
	if not baseline:
		check(st.selection.visible and st.warning_label.visible and st.warning_label.text.contains("3"),"real three-second advance warning before deck lock")
		check(not st.status.visible,"warning replaces normal status")
	await capture("warning")
	check(kitchen.try_interact(1,&"beachcraba") and kitchen.state.held_item(1)==Item.DIRTY_CRAB,"actual legal pickup before closure")
	var second=kitchen.cooks[2]
	second.position=Vector3(-10.62,.025,-9.33);second.face(Vector3.FORWARD)
	check(kitchen.try_interact(2,&"beachshrimpa") and kitchen.state.held_item(2)==Item.DIRTY_SHRIMP,"actual second cook catches independent ingredient")
	second.position=Vector3(-14.16,.025,7.08);second.face(Vector3.RIGHT)
	check(kitchen.flight.launch(2,Vector2.RIGHT),"actual loose food launched from old dock")
	kitchen.advance_work(.6,{});kitchen.refresh_world()
	check(kitchen.flight.food.parcels.size()==1 and kitchen.state.held_item(2)==Item.EMPTY,"actual loose parcel settles")
	var parcel=kitchen.flight.food.parcels.values()[0]
	check(kitchen.motion.is_left(parcel.target),"loose food lies on outgoing dock")
	kitchen.advance_work(3.1,{});kitchen.refresh_world()
	check(kitchen.motion.is_transitioning() and kitchen.target_for(cook)==&"" and not kitchen.try_dash(1,Vector2.RIGHT) and not kitchen.flight.launch(1,Vector2.RIGHT),"authored movement and input lock")
	if not baseline:check(not st.selection.visible and not st.warning_label.visible,"cinematic hides outgoing marker")
	await capture("transition",true)
	kitchen.advance_work(2.0,{});kitchen.refresh_world()
	check(cook.position.x>9 and kitchen.state.held_item(1)==Item.DIRTY_CRAB,"actual migration preserves held catch")
	check(kitchen.state.orders.any(func(t):return t.recipe==kitchen.state.rules.recipes[4]),"first new menu released")
	kitchen.advance_work(2.0,{});kitchen.refresh_world()
	check(st.submerged and not st.visible and not st.focus_available(kitchen.state),"submerged site unavailable")
	check(kitchen.flight.food.parcels.size()==1 and parcel.target.x>9 and kitchen.motion.support(parcel.target)!=null,"settled food migrates to actual new safe deck")
	second.position=parcel.target+Vector3.UP*.025
	var loose_id:int=kitchen.flight.nearby(2)
	check(loose_id>0 and kitchen.flight.pick(2,loose_id) and kitchen.state.held_item(2)==Item.DIRTY_SHRIMP and kitchen.flight.food.parcels.is_empty(),"actual migrated loose catch picked once")
	check(kitchen.motion.support(Vector3(-14.16,0,-7.08))==null and kitchen.motion.support(cook.position)!=null,"original hazardous water remains")
	await capture("incoming",true)
	kitchen.advance_work(330.1-kitchen.state.elapsed,{});kitchen.refresh_world()
	check(kitchen.state.orders.size()==1 and kitchen.state.orders[0].recipe==kitchen.state.rules.recipes[11],"second menu switches on exact schedule")
	await capture("third_menu",true)
	print("FINALE FOCUS ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
