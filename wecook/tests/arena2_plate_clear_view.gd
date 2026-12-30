extends "res://tests/arena2_focus_view.gd"

func label_button(actor:int,id:StringName,title:String)->void:
	check(room.duel_state().can_use(actor,id) and room.duel_state().touch_action_label(actor,id)==title,"actual shared inherited hand label "+title)
	button(actual_local,actor,title,true)
func id_for(actor:int,name:String)->StringName:
	return StringName(("a_" if actor==1 else "b_")+name)
func plate_under_block(actor:int,dir:String)->void:
	var other:=3-actor
	var state:=room.duel_state()
	var counter:=id_for(actor,"work_3")
	var own_switch:=state.SWITCHES[actor-1]
	var board:=id_for(actor,"prep")
	# Original shared race has unlimited automatic blanks. This is an
	# actual separate owned blank on the normal staging worktop.
	use_at(actor,id_for(actor,"plates"));use_at(actor,counter)
	check(state.slots[counter].item==State.Item.PLATE and state.held_item(actor)==State.Item.EMPTY,"actual staged own clean plate")
	prep(actor,"a_" if actor==1 else "b_","fish","prep")
	room.advance_work(state.rules.chop_time+.01,{actor:board})
	use_at(actor,board)
	check(state.held_item(actor)==State.Item.CUT_FISH and state.team_stats(actor)[0]==0,"actual own sliced fish")
	# The opposing chef uses the genuine reachable interference switch.
	use_at(other,own_switch,1.1)
	check(state.blocked(actor) and room.obstacles[actor-1].visible and room.obstacles[actor-1].collision_layer==1,"actual opponent crate blocks side")
	face_at(actor,counter)
	var plan:=state.resolve_hand_plan(actor,counter)
	check(plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_SURFACE and plan.z==State.Item.FISH_PLATE,"actual counter plate completes own sashimi and frees hand")
	var rival_id:=state.SWITCHES[other-1]
	var rival_timer:float=state.slots[rival_id].timer
	var other_text:=tr("Recharge %ds")%ceili(rival_timer) if rival_timer>.01 else tr("Free hands")
	cue(actor,tr("Plate on counter %ds")%rem(actor),other_text,true)
	label_button(actor,counter,"Plate")
	await actual_frame(dir,"plate_under_%d"%actor)
	use_at(actor,counter)
	check(state.held_item(actor)==State.Item.EMPTY and state.slots[counter].item==State.Item.FISH_PLATE and state.blocked(actor),"real completed dish stays safe, hands free while crate active")
	face_at(actor,own_switch,-1.1)
	button(actual_local,actor,"Clear",true)
	use_at(actor,own_switch,-1.1)
	check(not state.blocked(actor) and state.slots[own_switch].timer==11.0 and not room.obstacles[actor-1].visible and room.obstacles[actor-1].collision_layer==0,"actual clear preserves exact original recharge")
	# Opponent with a real blank still cannot exchange or take an owned
	# finished meal across the team boundary, despite the shared fallback.
	use_at(other,id_for(other,"plates"))
	face_at(other,counter)
	check(state.resolve_hand(other,counter)==State.HandAction.REJECT and state.touch_action_label(other,counter).is_empty(),"rival plate cannot use canonical own-only label")
	button(actual_local,other,"Place",false)
	await actual_frame(dir,"protected_%d"%actor)
	reject_at(other,counter)
	check(state.held_item(other)==State.Item.PLATE and state.slots[counter].item==State.Item.FISH_PLATE,"rival attempt preserves both actual plates")
	use_at(other,id_for(other,"plates"))
	# The real owner has a legal blank exchange, not a generic Place.
	use_at(actor,id_for(actor,"plates"));face_at(actor,counter)
	check(state.resolve_hand(actor,counter)==State.HandAction.PLATE_SWAP,"actual owner swap")
	label_button(actor,counter,"Swap");await actual_frame(dir,"swap_%d"%actor)
	use_at(actor,counter)
	check(state.held_item(actor)==State.Item.FISH_PLATE and state.slots[counter].item==State.Item.PLATE,"original finished dish and exchanged blank both remain")
	use_at(actor,id_for(actor,"hatch"))
	check(state.team_stats(actor)[0]==100 and state.team_stats(actor)[1]==1,"actual distinct first service")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if "--english" in args:
		TranslationServer.set_locale("en")
		check(TranslationServer.get_locale().begins_with("en") and tr("Clear")=="Clear","actual English locale")
	game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(1);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Scene.resource_path,"unchanged formal shared flag")
	game.page.preview.render_now();await actual_frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;actual_local=game.local_activity
	check(is_instance_valid(actual_local) and actual_local.kitchens[0]==actual_local.kitchens[1],"actual one shared split kitchen")
	if not is_instance_valid(actual_local):quit(1);return
	room=actual_local.shared_world
	actual_local.set_physics_process(false);actual_local.phase=actual_local.Phase.PLAYING;actual_local._set_blocked(false)
	room.set_physics_process(false);room.start_shift(true);room.set_physics_process(false)
	var state:=room.duel_state()
	check(room.stations.size()==26 and state.rules.plate_stock==0 and state.rules.auto_plates and state.rules.ticket_lifetime==32 and state.rules.order_schedule.size()==37,"unchanged 26 stations and original order pace")
	check(state.COOLDOWN==15 and state.ACTIVE_FOR==4,"original exact interference timers")
	for id in room.stations:
		if String(id).begins_with("a_"):
			check(room.stations[StringName("b_"+String(id).substr(2))].position.is_equal_approx(room.stations[id].position*Vector3(-1,1,1)),"mirror station")
	check(actual_local.pads.size()==(2 if "--touch" in args else 0),"actual controls")
	await plate_under_block(2,dir)
	check(state.team_stats(1)[0]==0,"east first service does not credit west")
	await plate_under_block(1,dir)
	check(state.team_stats(1)[0]==100 and state.team_stats(2)[0]==100,"both mirrored first services")
	# Same shared inherited plate label when the hand is the actual plate
	# and the sliced shrimp is still on its own real board.
	room.advance_work(maxf(0,8.01-state.elapsed),{})
	prep(1,"a_","shrimp","prep_2");prep(2,"b_","shrimp","prep_2")
	var work:Dictionary[int,StringName]={1:&"a_prep_2",2:&"b_prep_2"}
	room.advance_work(state.rules.chop_time+.01,work)
	for actor in 2:
		var team:=actor+1
		var board:=id_for(team,"prep_2")
		use_at(team,id_for(team,"plates"));face_at(team,board)
		var plan:=state.resolve_hand_plan(team,board)
		check(plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_HAND and plan.z==State.Item.SHRIMP_PLATE,"actual own board combination")
		label_button(team,board,"Plate");await actual_frame(dir,"board_%d"%team)
		use_at(team,board);use_at(team,id_for(team,"hatch"))
	check(state.team_stats(1)[0]==215 and state.team_stats(2)[0]==215 and state.team_stats(1)[1]==2 and state.team_stats(2)[1]==2,"actual two separate scores both 215")
	await actual_frame(dir,"tie")
	room.advance_work(300,{})
	actual_local._finish();check(actual_local.phase==actual_local.Phase.RESULTS and actual_local.round_data.winner()==0,"actual tied result")
	actual_local.restart();check(not room.duel_state().blocked(1) and not room.duel_state().blocked(2),"actual rematch clears both temporary obstacles")
	print("CLASH PLATE CLEAR ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
