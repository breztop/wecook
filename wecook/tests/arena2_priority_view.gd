extends "res://tests/arena2_clash_view.gd"
## Same world's actual own/opponent ledgers, actions and two local HUDs.
var room:Shared
var actual_local
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	# Physics is frozen for deterministic real interactions. Reframe via
	# the production split-view follow target after moving a chef to its
	# capsule approach, rather than capturing a stale previous camera.
	if is_instance_valid(actual_local):
		for i in actual_local.personal_cameras.size():actual_local._frame_side(i)
		actual_local._update_hud()
	await snap(dir.path_join(name+".png"))
func face_at(actor:int,id:StringName,offset:=0.0)->void:
	var station=room.stations[id]
	var z:=offset if offset!=0.0 else (1.10 if station.position.z<0 else -1.10)
	var at:Vector3=station.position+Vector3(0,0,z)
	room.cooks[actor].position=at
	room.cooks[actor].face((station.position-at).slide(Vector3.UP).normalized())
	var target:=room.target_for(room.cooks[actor])
	room.focused[actor]=target
	check(target==id and pad_clear(room,at),"actual supported facing "+String(id))
func use_at(actor:int,id:StringName,offset:=0.0)->void:
	face_at(actor,id,offset)
	check(room.try_interact_result(actor,id) in [Shared.UseResult.APPLIED,Shared.UseResult.HOLD],"actual use "+String(id))
	room.refresh_world()
func reject_at(actor:int,id:StringName,offset:=0.0)->void:
	face_at(actor,id,offset)
	check(room.try_interact_result(actor,id)==Shared.UseResult.REJECTED,"real rejected "+String(id))
	room.refresh_world()
func button(local,actor:int,title:String,available:bool)->void:
	if local.pads.is_empty():return
	local._update_hud()
	var pad=local.pads[actor-1]
	check(pad._button_title(&"use_station")==tr(title) and pad.available==available,"actual touch button "+pad.verb+" ready "+str(pad.available))
	check(pad.get_theme_default_font().get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"actual touch label fits")
func prep(actor:int,prefix:String,ingredient:String,board:String)->void:
	use_at(actor,StringName(prefix+ingredient))
	use_at(actor,StringName(prefix+board))
func collect_plate(actor:int,prefix:String,board:String)->void:
	use_at(actor,StringName(prefix+board))
	use_at(actor,StringName(prefix+"plates"))

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(1);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Scene.resource_path,"formal shared arena entry preview")
	game.page.preview.render_now()
	await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	actual_local=local
	check(is_instance_valid(local) and local.kitchens[0]==local.kitchens[1],"real shared two-seat entry")
	if not is_instance_valid(local):quit(1);return
	room=local.shared_world
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false);room.set_physics_process(false)
	room.start_shift(true);room.set_physics_process(false)
	var state:=room.duel_state()
	check(room.stations.size()==26 and state.rules.plate_stock==0 and state.rules.auto_plates and state.rules.ticket_lifetime==32 and state.rules.order_schedule.size()==37,"original shared fixture and race rules")
	check(state.COOLDOWN==15 and state.ACTIVE_FOR==4,"unchanged attack timers")
	for id in room.stations:
		if String(id).begins_with("a_"):
			var b:=StringName("b_"+String(id).substr(2))
			check(room.stations[b].position.is_equal_approx(room.stations[id].position*Vector3(-1,1,1)),"real mirrored fixture")
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual requested controls")
	# Actor 1 can reach actor 2's switch. The target footprint really
	# contains actor 2, so prompt, touch enable and rule must all reject.
	face_at(1,&"b_switch",1.1)
	room.cooks[2].position=room.obstacles[1].position
	room.refresh_world()
	check(room.obstacle_blocker(2)==1 and not state.can_use(1,&"b_switch"),"busy real pad is unavailable in hand resolver")
	check(state.action_hint(1,&"b_switch")=="A player is in the obstacle area","contextual reason agrees with occupancy")
	button(local,1,"Block",false)
	tactical(local,0,"准备","区域占用")
	await frame(dir,"busy")
	check(room.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED and state.slots[&"b_switch"].timer==0,"busy pad rejection does not start cooldown")
	room.cooks[2].position=room.spawns[2].position
	room.refresh_world()
	check(state.can_use(1,&"b_switch"),"free real pad is usable")
	button(local,1,"Block",true)
	await frame(dir,"ready")
	# Both players perform real simultaneous prep, not writing items.
	# Different dishes make team-specific order matching observable.
	prep(1,"a_","fish","prep");prep(2,"b_","shrimp","prep_2")
	var work:Dictionary[int,StringName]={1:&"a_prep",2:&"b_prep_2"}
	room.advance_work(state.rules.chop_time+.01,work)
	collect_plate(1,"a_","prep");collect_plate(2,"b_","prep_2")
	check(state.held_item(1)==State.Item.FISH_PLATE and state.held_item(2)==State.Item.SHRIMP_PLATE and state.elapsed<8,"real simultaneous different dishes")
	reject_at(2,&"b_hatch")
	check(state.team_stats(2)[0]==0 and state.held_item(2)==State.Item.SHRIMP_PLATE,"unmatched plate rejected intact")
	use_at(1,&"a_hatch")
	check(state.team_stats(1)[0]==100 and state.team_stats(2)[0]==0,"first team only served its own order")
	use_at(1,&"b_switch",1.1)
	check(state.blocked(2),"real attack on east kitchen")
	tactical(local,1,tr("Free hands %ds")%4,"先放下物品",true)
	await frame(dir,"stage")
	use_at(2,&"b_work_4")
	check(state.slots[&"b_work_4"].item==State.Item.SHRIMP_PLATE and state.held_item(2)==State.Item.EMPTY,"real unmatched plate staged safely")
	reject_at(1,&"b_work_4")
	check(state.slots[&"b_work_4"].item==State.Item.SHRIMP_PLATE and state.held_item(1)==State.Item.EMPTY,"attacker cannot steal staged rival plate")
	face_at(2,&"b_switch",-1.1)
	button(local,2,"Clear",true)
	tactical(local,1,tr("Clear %ds")%4,"开关可用",true)
	await frame(dir,"clear")
	use_at(2,&"b_switch",-1.1)
	check(not state.blocked(2) and is_equal_approx(state.slots[&"b_switch"].timer,11.0),"clear retains exact original cooldown")
	button(local,2,"Clear",false)
	room.advance_work(maxf(0,8.01-state.elapsed),{})
	use_at(2,&"b_work_4")
	use_at(2,&"b_hatch")
	check(state.team_stats(2)[0]==100 and state.team_stats(1)[0]==100,"rival serves own later order, not first team's ledger")
	# P1 now makes shrimp for its still-live ticket; P2 already served
	# that shrimp ticket. The selected ledger deliberately remains P2.
	prep(1,"a_","shrimp","prep_2")
	room.advance_work(state.rules.chop_time+.01,{1:&"a_prep_2"})
	collect_plate(1,"a_","prep_2")
	state.select_team(2)
	check(state.matching_order(State.Item.SHRIMP_PLATE)<0 and state._team_order(1,State.Item.SHRIMP_PLATE)>=0,"actual ledger differs at same held dish")
	use_at(2,&"a_switch",1.1)
	check(state.blocked(1) and room.clash_status(1).text.contains(tr("Serve first %ds")%4),"defender with its own matching dish should serve first")
	tactical(local,0,tr("Serve first %ds")%4,tr("Recharge %ds")%ceili(state.slots[&"b_switch"].timer),true)
	await frame(dir,"serve_first")
	TranslationServer.set_locale("en")
	tactical(local,0,tr("Serve first %ds")%4,tr("Recharge %ds")%ceili(state.slots[&"b_switch"].timer),true)
	await frame(dir,"english")
	TranslationServer.set_locale("zh_CN")
	reject_at(1,&"b_hatch")
	check(state.held_item(1)==State.Item.SHRIMP_PLATE,"wrong team's hatch cannot consume matched plate")
	use_at(1,&"a_hatch")
	check(state.team_stats(1)[0]==215 and state.team_stats(2)[0]==100 and state.blocked(1),"actual serving during active interference earns only own points")
	await frame(dir,"score")
	# P2 completes its still-live first fish order while P1's fish order
	# was already consumed earlier, then the active crate self-expires.
	prep(2,"b_","fish","prep")
	room.advance_work(state.rules.chop_time+.01,{2:&"b_prep"})
	collect_plate(2,"b_","prep");use_at(2,&"b_hatch")
	check(state.team_stats(1)[0]==215 and state.team_stats(2)[0]==215 and not state.blocked(1),"equal real fish/shrimp points and crate self-expiry")
	local._update_hud();await frame(dir,"tie")
	room.advance_work(300,{})
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual draw")
	local.restart()
	check(room.duel_state().team_stats(1)[0]==0 and room.duel_state().team_stats(2)[0]==0 and not room.duel_state().blocked(1) and not room.duel_state().blocked(2),"actual rematch clears scores and crates")
	print("ARENA2 PRIORITY ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
