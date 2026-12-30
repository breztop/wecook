extends "res://tests/world24_harbor_flow.gd"
const CAPTURED:=Vector3(31.2021,.025,.495147)
var baseline:=false
func capture(name:String)->void:
	for a in kitchen.actor_ids:kitchen.focused[a]=kitchen.target_for(kitchen.cooks[a])
	kitchen.refresh_world();active_game._refresh_hud();await snap(name)
	print("WARP RENDER ",name," draw ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(29));active_game._select_level(29);active_game._start_shift(true);kitchen=active_game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(29)==32 and kitchen.state.rules.duration==378 and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==14 and kitchen.state.rules.recipes.size()==4,"actual original display33 rules")
	active_game._refresh_hud()
	var title_label:Label=active_game.hud.get_node("Layout/Top/LevelBadge/Shift")
	check(title_label.text=="虫洞意面","existing actual Chinese HUD title")
	for ch in title_label.text:check(title_label.get_theme_font("font").has_char(ch.unicode_at(0)),"actual title glyph "+ch)
	kitchen.set_view(0);kitchen.set_zoom(3.0);kitchen.camera.position=kitchen._overview
	var cook=kitchen.cooks[1];var previous:=Vector3(-4.13,.025,-1.77)
	cook.position=previous;cook.face(Vector3.FORWARD);kitchen.cooks[2].position=kitchen.spawns[2].position
	check(kitchen.motion.support(previous)!=null and kitchen.motion.support(CAPTURED)==null,"actual prior support and captured LAN bad sample")
	await capture("supported_before")
	# Replay exact observed LAN sample in actual engine, NOT a live network frame.
	var shown:Vector3=CAPTURED if baseline else kitchen.motion.presentation_peer_position(cook,CAPTURED)
	cook.position=shown;cook.avatar.position.x=0;cook.avatar.position.z=0
	check(shown==(CAPTURED if baseline else previous),"observed sample replay contract")
	check((kitchen.motion.support(shown)==null)==baseline,"old off-map vs candidate supported")
	await capture("captured_sample")
	var endpoint:Vector3=kitchen.motion.portals[1]+Vector3.UP*.025
	var valid:Vector3=endpoint if baseline else kitchen.motion.presentation_peer_position(cook,endpoint)
	check(endpoint==valid and kitchen.motion.support(valid)!=null,"normal valid right portal arrival unmodified")
	cook.position=valid;await capture("supported_arrival")
	kitchen.advance_work(181.0,{});await capture("lights_after_180")
	print("WARP REPLAY ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
