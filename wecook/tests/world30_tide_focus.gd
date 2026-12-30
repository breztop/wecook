extends "res://tests/world24_harbor_flow.gd"
const TideSync:=preload("res://network/kitchen_sync.gd")
var baseline:=false

func capture(name:String)->void:
	if directory.is_empty():return
	active_game._refresh_hud();await snap(name)
	print("TIDE RENDER ",name," draw ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(26));active_game._select_level(26);active_game._start_shift(true);kitchen=active_game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(26)==29 and kitchen.state.rules.duration==300,"formal displayed30 correct original")
	active_game._refresh_hud()
	var title_label:Label=active_game.hud.get_node("Layout/Top/LevelBadge/Shift")
	check(title_label.text=="潮水捕捞","actual localized Tidal Catch title")
	for ch in title_label.text:
		check(title_label.get_theme_font("font").has_char(ch.unicode_at(0)),"actual title glyph "+ch)
	var tide=kitchen.motion
	var cook=kitchen.cooks[2]
	var live=kitchen.stations[&"crab_2"]
	var gone=kitchen.stations[&"lobster_0"]
	cook.position=Vector3(6.7,.025,-.75)
	check(kitchen.try_interact(2,&"lobster_0"),"actual lobster taken")
	cook.position=Vector3(.48,.025,.8)
	check(kitchen.try_interact(2,&"handoff2"),"actual dirty lobster staged")
	check(kitchen.state.held_item(2)==Item.EMPTY and kitchen.state.slots[&"lobster_0"].item==Item.EMPTY and kitchen.state.slots[&"handoff2"].item==Item.DIRTY_LOBSTER,"no synthetic depletion")
	cook.face(Vector3.LEFT)
	for x in [7.15,7.25,7.35,7.45,7.55]:
		cook.position=Vector3(x,.025,-.70)
		check(kitchen._can_reach(cook,&"crab_2") and kitchen.state.can_use(2,&"crab_2") and kitchen._can_reach(cook,&"lobster_0"),"original shared authored range for both stations")
		var id:=kitchen.target_for(cook)
		print("TIDE EMPTY TARGET ",x," ",id)
		check(id==(&"lobster_0" if baseline else &"crab_2"),"actual target prioritization")
	cook.position=Vector3(7.25,.025,-.70);kitchen.focused[2]=kitchen.target_for(cook);kitchen.refresh_world()
	check(gone.selection.visible==false and live.selection.visible==not baseline,"actual ring appears on live animal only")
	await capture("depleted_neighbor")
	if not baseline:
		var replica:Kitchen=load("res://levels/level_27/kitchen.tscn").instantiate();root.add_child(replica)
		replica.start_shift(true);replica.set_physics_process(false)
		check(TideSync.new(replica).apply(TideSync.new(kitchen).snapshot(1,1),1,0)==1,"original snapshot shape")
		check(replica.state.slots[&"lobster_0"].item==Item.EMPTY and replica.state.slots[&"crab_2"].item==Item.DIRTY_CRAB,"replica actual empty/live slots")
		var remote=replica.cooks[2]
		remote.position=Vector3(7.25,.025,-.70);remote.face(Vector3.LEFT)
		check(replica.target_for(remote)==&"crab_2","replica focus agrees with authority without new sync field")
		replica.free()

		check(kitchen.try_interact(2,kitchen.focused[2]) and kitchen.state.held_item(2)==Item.DIRTY_CRAB,"actual live neighbor caught")
		cook.position=Vector3(.48,.025,-.8);check(kitchen.try_interact(2,&"handoff1"),"actual crab stages distinct ordinary table")
	# Wet-time refill and true visibility are unaltered, including depleted sites.
	kitchen.advance_work(20.0,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"lobster_0"].item==Item.DIRTY_LOBSTER and gone.submerged and not gone.visible,"same real underwater refill")
	await capture("high")
	kitchen.advance_work(20.0,{})
	kitchen.refresh_world()
	cook.position=Vector3(6.7,.025,-.75);cook.face(Vector3.LEFT)
	check(not gone.submerged and kitchen.target_for(cook)==&"lobster_0","original refill returns target")
	kitchen.focused[2]=kitchen.target_for(cook);kitchen.refresh_world();await capture("reexposed")
	print("TIDE FOCUS ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
