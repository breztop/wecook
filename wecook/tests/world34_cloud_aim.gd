extends "res://tests/world27_cove_pipeline.gd"

func warning_visible(node:Node)->bool:
	if node is Label and node.is_visible_in_tree() and node.text=="可能坠入云层":return true
	for child in node.get_children():
		if warning_visible(child):return true
	return false

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(30));active_game._select_level(30);active_game._start_shift(true);kitchen=active_game.kitchen
	kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(30)==33 and kitchen.state.rules.duration==390.0 and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==12 and kitchen.state.rules.recipes.size()==3,"original display34 rules")
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	check(route_use(&"flour",1) and kitchen.state.held_item(1)==Item.FLOUR,"actual flour stock")
	var cook=kitchen.cooks[1]
	cook.position=Vector3(-9.44,.025,-.59);cook.face(Vector3.BACK)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	kitchen.set_view(0);kitchen.set_zoom(3);kitchen.camera.position=kitchen._overview
	var path=kitchen.flight.aim_path(1,Vector2.DOWN)
	check(path.valid and path.station==&"" and kitchen.motion.support(path.target)==null,"actual unsupported open-air aim")
	kitchen.flight.aim_axes[1]=Vector2.DOWN;kitchen.flight.aiming[1]=true;cook.aiming=true
	kitchen.refresh_world();kitchen.flight.render();active_game._refresh_hud()
	print("CLOUD AIM target=",path.target," risk=",kitchen.flight.water_risk[1]," ring=",kitchen.flight.dots[1].get_child(9).material_override.albedo_color," warning=",warning_visible(active_game.hud))
	check(kitchen.flight.water_risk[1],"unsupported cloud throw warned")
	check(kitchen.flight.dots[1].get_child(9).material_override.albedo_color==Color("#ff6659"),"actual red unsupported aim")
	check(warning_visible(active_game.hud),"actual Chinese HUD cloud warning")
	await snap("unsupported_aim")
	var safe:=false
	for axis in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2(1,-1),Vector2(1,1)]:
		var supported=kitchen.flight.aim_path(1,axis)
		if supported.valid and (not supported.station.is_empty() or kitchen.motion.support(supported.target)!=null):
			kitchen.flight.aim_axes[1]=axis;kitchen.flight.render()
			check(not kitchen.flight.water_risk[1],"actual supported target not falsely warned")
			safe=true;break
	check(safe,"actual supported aim found")
	kitchen.flight.aim_axes[1]=Vector2.DOWN;kitchen.flight.render()
	check(kitchen.flight.launch(1,Vector2.DOWN),"actual unsupported flour throw launched")
	kitchen.advance_work(.6,{})
	check(kitchen.flight.food.parcels.is_empty() and kitchen.state.held_item(1)==Item.EMPTY,"original open air throw disappears")
	print("CLOUD AIM COMPLETE ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
