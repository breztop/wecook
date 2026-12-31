extends "res://tests/arena3_staging_view.gd"
## Both actual kitchens exercise rice-first and nori-first assembly with finite plates.
func verb(side:int,id:StringName,title:String,tag:String,dir:String)->void:
	var plan:=kitchen.state.resolve_hand_plan(1,id)
	check(plan.x!=State.HandAction.REJECT,"canonical legal "+tag)
	var cook=kitchen.cooks[1]
	var station=kitchen.stations[id]
	var focused:=false
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id
			focused=true
			break
	check(focused,"actual focused "+tag)
	if not local.pads.is_empty():local.pads[side].update_actions(kitchen,1)
	check(kitchen.state.touch_action_label(1,id)==title,"canonical "+tag+" expected "+title+" got "+kitchen.state.touch_action_label(1,id))
	if not local.pads.is_empty():
		check(local.pads[side].available and local.pads[side]._button_title(&"use_station")==tr(title),"visible actual button "+tag+" expected "+tr(title)+" got "+local.pads[side]._button_title(&"use_station"))
	if not local.pads.is_empty():
		var font:Font=local.pads[side].get_theme_default_font()
		check(font.get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"actual touch label fits "+title)
		for ch in tr(title):check(font.has_char(ch.unicode_at(0)),"actual touch label glyph "+ch)
	await frame(dir,tag)
	print("HEAT ACTION ",tag," plan ",plan," actual ",kitchen.state.touch_action_label(1,id))

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	var locale:="en" if "--english" in args else "zh_CN"
	root.size=Vector2i(1200,675);TranslationServer.set_locale(locale)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(2);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[2],"actual arena 3 entry")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual two separate split kitchens")
	if not is_instance_valid(local):quit(1);return
	# Game preferences load at entry, so explicitly restore requested test language.
	TranslationServer.set_locale(locale)
	check(TranslationServer.get_locale()==locale and tr("Cook rice")==("Cook rice" if locale=="en" else "加米"),"actual requested locale")
	print("HEAT ACTION locale ",TranslationServer.get_locale()," cook=",tr("Cook rice"))
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch/desktop layout")
	for side in 2:
		reset_room(local.kitchens[side])
		check(kitchen.stations.size()==28 and kitchen.state.clean_plates==2 and kitchen.state.rules.ticket_lifetime==48,"unchanged 28 fixtures and finite plates")
		use_connected(&"rice",1)
		await verb(side,&"stove","Cook rice","fill_%d"%side,dir)
		use_connected(&"stove",1)
		check(kitchen.state.slots[&"stove"].item==State.Item.POT_RAW,"real rice heating")
		fish_plate();use_connected(&"hatch",1)
		check(kitchen.state.score==100 and kitchen.state.awaiting_pickup==1,"actual sashimi served")
		fish_plate()
		hot(&"stove")
		if side==0:
			await verb(side,&"stove","Add rice","rice_%d"%side,dir)
			use_connected(&"stove",1)
			check(kitchen.state.held_item(1)==State.Item.FISH_RICE and kitchen.state.slots[&"stove"].item==State.Item.POT,"real rice-first fish half dish")
			check(kitchen.state.resolve_hand_plan(1,&"nori").z==State.Item.FISH_ROLL,"nori actually completes this rice-first dish")
			feedback(side,tr("Add nori"))
			await verb(side,&"nori","Add nori","nori_%d"%side,dir)
			use_connected(&"nori",1)
		else:
			await verb(side,&"nori","Add nori","nori_%d"%side,dir)
			use_connected(&"nori",1)
			check(kitchen.state.held_item(1)==State.Item.FISH_NORI,"real nori-first half dish")
			use_connected(&"work_4",1);use_connected(&"stove",1)
			await verb(side,&"work_4","Pour rice","pour_%d"%side,dir)
			use_connected(&"work_4",1)
			check(kitchen.state.held_item(1)==State.Item.POT and kitchen.state.slots[&"work_4"].item==State.Item.FISH_ROLL,"actual surface rice pour preserves pot")
			await verb(side,&"stove","Return pot","return_%d"%side,dir)
			use_connected(&"stove",1);use_connected(&"work_4",1)
		check(kitchen.state.held_item(1)==State.Item.FISH_ROLL,"actual completed fish sushi")
		use_connected(&"work_4",1)
		use_connected(&"returns",1);use_connected(&"sink",1,kitchen.state.rules.wash_time+0.1);use_connected(&"drain",1)
		check(kitchen.state.held_item(1)==State.Item.PLATE and kitchen.state.slots[&"work_4"].item==State.Item.FISH_ROLL,"real washed plate and staged sushi")
		await verb(side,&"work_4","Swap","swap_%d"%side,dir)
		use_connected(&"work_4",1)
		check(kitchen.state.held_item(1)==State.Item.FISH_ROLL and kitchen.state.slots[&"work_4"].item==State.Item.PLATE,"real blank stays on counter")
		kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{});use_connected(&"hatch",1)
		check(kitchen.state.score==255 and kitchen.state.served==2,"actual two dishes 255")
		use_connected(&"returns",1);use_connected(&"sink",1,kitchen.state.rules.wash_time+0.1)
		check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==1 and kitchen.state.slots[&"work_4"].item==State.Item.PLATE,"finite two washed, no duplicate")
		await frame(dir,"wash_%d"%side)
	check(local.kitchens[0].state.served==2 and local.kitchens[1].state.served==2,"independent mirrored results")
	var empty_work:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty_work)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual tie")
	local.restart();check(local.kitchens[0].state.clean_plates==2 and local.kitchens[1].state.clean_plates==2,"real rematch resets stock")
	await frame(dir,"restart")
	# Real rematch starts with both fresh finite plates. Exchange a genuine
	# nori half-dish on each side rather than silently losing the other blank.
	for side in 2:
		reset_room(local.kitchens[side])
		sushi_base();use_connected(&"work_4",1);use_connected(&"plates",1)
		check(kitchen.state.clean_plates==0 and kitchen.state.slots[&"work_4"].item==State.Item.FISH_NORI,"real partial and spare blank")
		await verb(side,&"work_4","Swap","partial_swap_%d"%side,"")
		use_connected(&"work_4",1)
		check(kitchen.state.held_item(1)==State.Item.FISH_NORI and kitchen.state.slots[&"work_4"].item==State.Item.PLATE,"real partial swap preserves both plates")
	print("HEAT ACTION checks ",checks," failures ",failures)
	game.queue_free()
	for _drain in 15:
		await process_frame
		if not dir.is_empty():await RenderingServer.frame_post_draw
	quit(int(failures>0))
