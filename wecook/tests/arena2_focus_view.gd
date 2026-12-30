extends "res://tests/arena2_priority_view.gd"
var baseline:=false
func measure(label:String,actor:int)->void:
	var start:=Time.get_ticks_usec()
	for i in 5000:room.clash_status(actor)
	var elapsed:=Time.get_ticks_usec()-start
	print("CLASH PERF ",label," 5000 status reads ",elapsed,"us per ",float(elapsed)/5000.0," static_MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576)
func cue(actor:int,own:String,rival:String,urgent:=false)->void:
	if not baseline:
		tactical(actual_local,actor-1,own,rival,urgent)
		var panel:Control=actual_local.huds[actor-1].bottom.get_node("Feedback")
		var label:Label=panel.get_node("Coach")
		check(panel.get_global_rect().grow(.1).encloses(label.get_global_rect()) and actual_local.views[actor-1].get_visible_rect().grow(.1).encloses(panel.get_global_rect()),"actual tactical panel inside own viewport")
		check(label.get_minimum_size().x<=label.size.x+.1 and label.get_minimum_size().y<=label.size.y+.1,"actual shaped tactical text fits")
	else:
		var actual:Dictionary=room.clash_status(actor)
		print("CLASH BASELINE want ",own," / ",rival," got ",actual.text.replace("\n"," | "))
		check(actual.text.get_slice("\n",0).contains(own) and actual.text.get_slice("\n",1).contains(rival),"baseline unavailable action guidance")
func actual_frame(dir:String,name:String)->void:
	await frame(dir,name)
	if not dir.is_empty():
		print("CLASH RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if not baseline and is_instance_valid(actual_local):
			for i in 2:
				var hud=actual_local.huds[i]
				var panel:Control=hud.bottom.get_node("Feedback")
				var hand:Control=hud.players[i]
				check(not hand.get_global_rect().intersects(panel.get_global_rect()),"post-draw physical hand and tactical panels separate")
				if not actual_local.pads.is_empty():
					var hint:Label=hand.get_node("InteractionHint")
					check(not ("WASD" in hint.text or "Arrows" in hint.text),"actual touch hint not keyboard legend")
func rem(team:int)->int:
	var state:=room.duel_state()
	return maxi(1,ceili(state.slots[state.SWITCHES[team-1]].timer-state.COOLDOWN+state.ACTIVE_FOR))
func finish_dash(actor:int)->void:
	for i in 45:
		if room.cooks[actor].dash_left<=0:break
		room.drive_actor(actor,Vector2.ZERO,1.0/60.0)
		room.advance_work(1.0/60.0,{})
	check(room.cooks[actor].dash_left<=0,"actual dash completed")
func launch_near_switch(actor:int,id:StringName)->bool:
	use_at(actor,&"a_fish" if actor==1 else &"b_fish")
	var target:Vector3=room.stations[id].position+Vector3(0,0,1.10)
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
		var origin:=target-Vector3(axis.x,0,axis.y)*4.5
		if not pad_clear(room,origin):continue
		room.cooks[actor].position=origin
		var parcel=room.flight.aim_path(actor,axis)
		if parcel.valid and parcel.station==&"" and parcel.target.distance_to(target)<.05:
			if not room.flight.launch(actor,axis):continue
			for i in 32:room.advance_work(1.0/60.0,{})
			room.refresh_world()
			room.cooks[actor].position=target
			room.advance_work(.01,{})
			return room.flight.nearby(actor)!=0
	return false
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	baseline="--baseline" in args
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(1);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Scene.resource_path,"formal second arena preview")
	game.page.preview.render_now();await actual_frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;actual_local=game.local_activity
	check(is_instance_valid(actual_local) and actual_local.kitchens[0]==actual_local.kitchens[1],"one shared kitchen formal local split")
	if not is_instance_valid(actual_local):quit(1);return
	var local=actual_local
	room=local.shared_world
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	room.set_physics_process(false);room.start_shift(true);room.set_physics_process(false)
	var state:=room.duel_state()
	check(room.stations.size()==26 and state.rules.plate_stock==0 and state.rules.auto_plates and state.rules.ticket_lifetime==32 and state.rules.order_schedule.size()==37,"original stations and pace")
	check(state.COOLDOWN==15 and state.ACTIVE_FOR==4,"original timers")
	for id in room.stations:
		if String(id).begins_with("a_"):
			check(room.stations[StringName("b_"+String(id).substr(2))].position.is_equal_approx(room.stations[id].position*Vector3(-1,1,1)),"real mirrored station")
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual requested controls")
	# Real size_changed callbacks must never restore the old centered
	# hand panel on top of the tactical strip, even between HUD ticks.
	for i in 2:
		local._update_hud();local._frame_side(i)
		var hud=local.huds[i]
		check(baseline or hud.players[i].position.x==247,"resize preserves tactical hand anchor")
	# A real dash starting within reach removes the selected action,
	# even though distance and target team's cooldown would allow it.
	room.cooks[2].position=room.spawns[2].position
	face_at(1,&"b_switch",1.1);button(local,1,"Block",true)
	check(room.try_dash(1,Vector2.UP),"real attacker dash begins")
	if not baseline:button(local,1,"Use",false) # before ordinary focus refresh, same frame as network dash
	room.advance_work(.01,{})
	check(room.focused[1]==&"" and room.try_interact_result(1,&"b_switch")==Shared.UseResult.OUT_OF_RANGE and state.slots[&"b_switch"].timer==0,"real dash suppresses use, no cooldown")
	button(local,1,"Use",false)
	cue(1,tr("Ready"),tr("Wait dash"))
	measure("attacker_dash",1);await actual_frame(dir,"attack_dash")
	finish_dash(1);face_at(1,&"b_switch",1.1);button(local,1,"Block",true)
	cue(1,tr("Ready"),tr("Place crate"))
	use_at(1,&"b_switch",1.1)
	check(state.blocked(2) and state.slots[&"b_switch"].timer==15,"actual attack, exact original timer")
	check(room.markers[1].text==("P2 · "+tr("Crate")) and room.hazard_markers[1].text=="4s","neutral shared marker, real countdown")
	# Defender holds raw fish at a legal owned counter. The command can
	# specifically advise its actual safe stage, not the rival's equipment.
	use_at(2,&"b_fish");face_at(2,&"b_work_1")
	check(state.resolve_hand(2,&"b_work_1")==State.HandAction.SURFACE_PLACE,"real legal owned stage plan")
	cue(2,tr("Stage item %ds")%rem(2),tr("Free hands"),true)
	button(local,2,"Place",true);measure("defender_stage",2);await actual_frame(dir,"safe_stage")
	TranslationServer.set_locale("en");await process_frame
	cue(2,tr("Stage item %ds")%rem(2),tr("Free hands"),true);await actual_frame(dir,"stage_en")
	TranslationServer.set_locale("zh_CN");await process_frame
	use_at(2,&"b_work_1")
	check(state.slots[&"b_work_1"].item==State.Item.FISH and state.held_item(2)==State.Item.EMPTY,"actual raw food remains safe")
	face_at(2,&"b_switch",-1.1);button(local,2,"Clear",true)
	check(room.try_dash(2,Vector2.DOWN),"real defender dash begins")
	room.advance_work(.01,{})
	check(room.focused[2]==&"" and room.try_interact_result(2,&"b_switch")==Shared.UseResult.OUT_OF_RANGE and state.blocked(2),"cannot clear during actual dash")
	button(local,2,"Use",false)
	cue(2,tr("Dash then clear %ds")%rem(2),tr("Switch ready"),true)
	await actual_frame(dir,"defend_dash")
	finish_dash(2);face_at(2,&"b_switch",-1.1);button(local,2,"Clear",true)
	cue(2,tr("Clear %ds")%rem(2),tr("Switch ready"),true)
	use_at(2,&"b_switch",-1.1)
	check(not state.blocked(2) and state.slots[&"b_switch"].timer==11.0,"actual early clear preserves original remaining recharge")
	button(local,2,"Clear",false)
	await actual_frame(dir,"cooldown")
	# Reverse: a real thrown owned ingredient lies beside the defender
	# switch. The canonical Use press picks it up before any station action.
	room.cooks[2].position=room.spawns[2].position
	check(launch_near_switch(1,&"a_switch"),"actual owned parcel lands near switch")
	var ground:=room.flight.nearby(1)
	check(ground!=0,"legitimate own pickup near switch")
	room.cooks[1].position=room.stations[&"a_switch"].position+Vector3(0,0,1.1)
	face_at(2,&"a_switch",-1.1);use_at(2,&"a_switch",-1.1)
	room.advance_work(.01,{})
	check(state.blocked(1) and room.focused[1]==&"" and room.flight.nearby(1)==ground,"real pickup action takes precedence over own switch")
	cue(1,tr("Pick up item %ds")%rem(1),tr("Recharge %ds")%ceili(state.slots[&"b_switch"].timer),true)
	button(local,1,"Take",true);await actual_frame(dir,"pickup")
	check(room.flight.pick(1,ground) and state.held_item(1)==State.Item.FISH,"actual same owned ingredient retrieved")
	# Rival counter must not be suggested or accept own raw food.
	face_at(1,&"b_work_1");button(local,1,"Place",false)
	cue(1,tr("Free hands %ds")%rem(1),tr("Recharge %ds")%ceili(state.slots[&"b_switch"].timer),true)
	reject_at(1,&"b_work_1")
	check(state.slots[&"b_work_1"].item==State.Item.FISH and state.held_item(1)==State.Item.FISH,"rival food not touched")
	face_at(1,&"a_work_3");cue(1,tr("Stage item %ds")%rem(1),tr("Recharge %ds")%ceili(state.slots[&"b_switch"].timer),true)
	use_at(1,&"a_work_3");face_at(1,&"a_switch",1.1)
	button(local,1,"Clear",true)
	use_at(1,&"a_switch",1.1)
	check(not state.blocked(1) and state.slots[&"a_switch"].timer==11.0,"actual reversed defense")
	await actual_frame(dir,"reverse_clear")
	# Both saved raw foods are cooked and served, not discarded or credited
	# to the wrong team. Real second shrimp ticket, actual equal results.
	use_at(1,&"a_work_3");use_at(1,&"a_prep")
	use_at(2,&"b_work_1");use_at(2,&"b_prep")
	room.advance_work(state.rules.chop_time+.01,{1:&"a_prep",2:&"b_prep"})
	collect_plate(1,"a_","prep");collect_plate(2,"b_","prep")
	use_at(1,&"a_hatch");use_at(2,&"b_hatch")
	room.advance_work(maxf(0,8.01-state.elapsed),{})
	prep(1,"a_","shrimp","prep_2");prep(2,"b_","shrimp","prep_2")
	room.advance_work(state.rules.chop_time+.01,{1:&"a_prep_2",2:&"b_prep_2"})
	collect_plate(1,"a_","prep_2");collect_plate(2,"b_","prep_2")
	use_at(1,&"a_hatch");use_at(2,&"b_hatch")
	check(state.team_stats(1)[0]==215 and state.team_stats(2)[0]==215 and state.team_stats(1)[1]==2 and state.team_stats(2)[1]==2,"actual separate two-dish scores despite both attacks")
	await actual_frame(dir,"tie")
	room.advance_work(300,{})
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual tied round")
	local.restart();check(not room.duel_state().blocked(1) and not room.duel_state().blocked(2),"actual rematch resets crates")
	print("ARENA2 FOCUS ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
