extends "res://tests/arena5_pipeline_view.gd"
## A focused, genuinely rejected action may never tell the player to work
## or pick up a bun while their hands contain an incompatible item.
const FULL:="Set down your held item first"
const WRONG:="Bring the right ingredient"

func reject(side:int,id:StringName,expected:String,tag:String,dir:String)->void:
	var state:=kitchen.state
	var slot:State.Slot=state.slots[id]
	# Expire any preceding actual notice before testing the focused cue.
	if not state.notice_for(1).is_empty():kitchen.advance_work(2.1,{})
	var cook=kitchen.cooks[1]
	var station=kitchen.stations[id]
	var reached:=false
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id
			reached=true;break
	var hand:=state.held_item(1)
	var item:=slot.item
	var timer:=slot.timer
	check(reached and hand!=Item.EMPTY and state.resolve_hand(1,id)==State.HandAction.REJECT,"actual reachable but illegal "+tag)
	check(state.action_hint(1,id)==expected,"actual raw rejected hint "+tag+" expected "+expected+" got "+state.action_hint(1,id))
	local._update_hud()
	var label:Label=local.huds[side].players[0].get_node("InteractionHint")
	check(label.tr(label.text)==tr(expected),"actual visible focused hint "+tag+" expected "+tr(expected)+" got "+label.tr(label.text))
	if not local.pads.is_empty():
		local.pads[side].update_actions(kitchen,1)
		check(not local.pads[side].available,"real unavailable Use "+tag)
	var actual:=kitchen.try_interact_result(1,id)
	check(actual==Kitchen.UseResult.REJECTED and state.held_item(1)==hand and slot.item==item and is_equal_approx(slot.timer,timer),"actual rejected press preserves hand, contents and work "+tag)
	local._update_hud()
	check(label.tr(label.text)==tr(expected),"actual rejection notice "+tag)
	for ch in tr(expected):check(label.get_theme_font("font").has_char(ch.unicode_at(0)),"real focused hint glyph "+ch)
	print("BAO REJECT ",tag," held ",hand," slot ",item," timer ",timer," state ",state.action_hint(1,id))
	await frame(dir,tag)
	kitchen.advance_work(2.1,{}) # allow real brief notice to expire, no work holds
	kitchen.refresh_world()

func plate()->void:
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.PLATE,"actual clean plate taken")
func return_plate()->void:
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==4,"same actual clean plate returned")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	var locale:="en" if "--english" in args else "zh_CN"
	root.size=Vector2i(1200,675)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(4);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[4],"actual fifth flag")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual independent kitchens")
	if not is_instance_valid(local):quit(1);return
	TranslationServer.set_locale(locale)
	check(TranslationServer.get_locale()==locale,"actual requested locale")
	print("BAO REJECT locale ",TranslationServer.get_locale()," expected ",tr(FULL))
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual input mode")
	for side in 2:
		reset_room(local.kitchens[side])
		check(kitchen.stations.size()==16 and kitchen.state.clean_plates==4 and kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==100,"original mirrored 16 stations and stock")
		var p1:=&"proof1" if side==0 else &"proof2"
		var p2:=&"proof2" if side==0 else &"proof1"
		var s1:=&"steam" if side==0 else &"steam_2"
		var s2:=&"steam_2" if side==0 else &"steam"
		plate()
		await reject(side,&"mix",WRONG,"empty_mix_%d"%side,dir)
		await reject(side,p1,WRONG,"empty_proof_%d"%side,dir)
		await reject(side,&"form",WRONG,"empty_form_%d"%side,dir)
		return_plate()
		use_connected(&"flour",1);use_connected(&"mix",1)
		plate()
		await reject(side,&"mix",FULL,"occupied_mix_%d"%side,dir)
		return_plate()
		check(kitchen.state.resolve_hand(1,&"mix")==State.HandAction.HOLD,"actual empty hand may knead")
		use_connected(&"mix",1,kitchen.state.rules.mix_time);use_connected(&"mix",1);use_connected(p1,1)
		wait_proof(p1);plate()
		await reject(side,p1,FULL,"risen_proof_%d"%side,dir)
		return_plate();use_connected(p1,1);use_connected(&"form",1)
		plate()
		await reject(side,&"form",FULL,"mantou_form_%d"%side,dir)
		return_plate();check(kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"actual empty hand shapes mantou")
		use_connected(&"form",1,State.BAO_FORM_TIME);use_connected(&"form",1);use_connected(s1,1);hot(s1)
		plate();collect(s1,Item.MANTOU_DISH);use_connected(&"hatch",1)
		check(kitchen.state.served==1 and kitchen.state.score==105 and kitchen.state.clean_plates==4,"actual served mantou without plate loss")
		proof(p2);wait_proof(p2);use_connected(p2,1);use_connected(&"roll",1)
		plate()
		await reject(side,&"roll",FULL,"occupied_roll_%d"%side,dir)
		return_plate();check(kitchen.state.resolve_hand(1,&"roll")==State.HandAction.HOLD,"actual empty hand rolls")
		use_connected(&"roll",1,State.BAO_ROLL_TIME);use_connected(&"roll",1);use_connected(&"form",1)
		use_connected(&"flour",1)
		await reject(side,&"form",FULL,"wrapper_form_%d"%side,dir)
		use_connected(&"bench_2",1)
		check(kitchen.state.slots[&"bench_2"].item==Item.FLOUR,"same wrong flour safely staged")
		chop(&"pork",&"prep",1);use_connected(&"form",1)
		plate();await reject(side,&"form",FULL,"pork_form_%d"%side,dir)
		return_plate();check(kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"same raw pork ID requires empty hand hold")
		use_connected(&"form",1,State.BAO_FORM_TIME);use_connected(&"form",1);use_connected(s2,1);hot(s2)
		plate();collect(s2,Item.PORK_BAO_DISH)
		kitchen.advance_work(maxf(0,30.01-kitchen.state.elapsed),{});use_connected(&"hatch",1)
		check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4 and kitchen.state.food_discarded==0 and kitchen.state.missed==0,"actual two correct dishes and no loss")
		await frame(dir,"score_%d"%side)
	check(local.kitchens[0].state.served==2 and local.kitchens[1].state.served==2,"both independent results")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual equal result")
	local.restart();check(local.kitchens[0].state.clean_plates==4 and local.kitchens[1].state.clean_plates==4,"actual rematch")
	print("BAO REJECT checks ",checks," failures ",failures)
	game.queue_free()
	for _i in 15:
		await process_frame
		if not dir.is_empty():await RenderingServer.frame_post_draw
	quit(int(failures>0))
