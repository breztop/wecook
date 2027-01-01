extends "res://tests/arena6_pipeline_view.gd"
## A focused, genuinely rejected action may never tell the player to work
## or pick up a tray while their hands contain an incompatible item.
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
	print("PIZZA REJECT ",tag," held ",hand," slot ",item," timer ",timer," state ",state.action_hint(1,id))
	await frame(dir,tag)
	kitchen.advance_work(2.1,{}) # allow real brief notice to expire, no work holds
	kitchen.refresh_world()

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	var locale:="en" if "--english" in args else "zh_CN"
	root.size=Vector2i(1200,675)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(5);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[5],"actual sixth flag")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual independent kitchens")
	if not is_instance_valid(local):quit(1);return
	TranslationServer.set_locale(locale)
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual input mode")
	var measures:Array=[]
	for side in 2:
		reset_room(local.kitchens[side])
		var tray:=&"tray" if side==0 else &"tray_2"
		var oven:=&"oven" if side==0 else &"oven_2"
		var other_tray:=&"tray_2" if side==0 else &"tray"
		var other_oven:=&"oven_2" if side==0 else &"oven"
		measures.append([regions[1].size(),route([&"dough",&"prep",&"tray",&"tomato",&"prep",&"tray",&"cheese",&"prep",&"tray",&"oven",&"plates",&"oven",&"hatch",&"oven",&"tray"])])
		check(kitchen.stations.size()==20 and kitchen.state.clean_plates==2 and not kitchen.state.rules.auto_plates,"original two finite plates and 20 stations")
		use_connected(tray,1);use_connected(&"bench_3",1)
		use_connected(&"plates",1)
		await reject(side,tray,WRONG,"empty_rack_plate_%d"%side,dir)
		use_connected(&"plates",1);use_connected(&"bench_3",1)
		check(kitchen.state.action_hint(1,tray)=="Place pizza tray","legal return still labelled")
		use_connected(tray,1)
		check(kitchen.state.action_hint(1,tray)=="Take pizza tray","legal take still labelled")
		load_pizza(tray,oven,&"")
		wait_hot(oven);use_connected(&"plates",1);use_connected(oven,1)
		check(kitchen.state.held_item(1)==Item.PIZZA_DISH and kitchen.state.slots[oven].item==Item.TRAY_0,"actual plated pizza leaves tray")
		await reject(side,oven,FULL,"oven_used_full_dish_%d"%side,dir)
		await reject(side,tray,WRONG,"empty_rack_full_dish_%d"%side,dir)
		use_connected(&"hatch",1)
		check(kitchen.state.action_hint(1,oven)=="Take pizza tray","legal empty hand oven take")
		use_connected(oven,1);use_connected(tray,1)
		check(kitchen.state.served==1 and kitchen.state.score==185,"actual on-time pizza recovered")
		load_pizza(other_tray,other_oven,&"sausage")
		wait_hot(other_oven)
		kitchen.advance_work(kitchen.state.rules.burn_grace+.02,{})
		kitchen.refresh_world()
		check(kitchen.state.slots[other_oven].item==Item.BURNT_TRAY,"actual burnt tray")
		use_connected(&"plates",1)
		await reject(side,other_oven,FULL,"oven_burnt_plate_%d"%side,dir)
		check(kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER, "legal rack plate return")
		cue(side,tr("Return clean plate"),true);touch_usable(side,&"plates");await frame(dir,"recover_plate_%d"%side)
		use_connected(&"plates",1);use_connected(other_oven,1);use_connected(other_tray,1)
		check(kitchen.state.slots[other_tray].item==Item.TRAY_0 and kitchen.state.slots[other_oven].item==Item.EMPTY,"actual burnt tray recovered")
		check(kitchen.state.clean_plates==1 and kitchen.state.food_burned==1,"unchanged finite plates and burned count")
		if side==0:check(local.kitchens[1].state.served==0,"opponent independent")
	check(measures[0]==measures[1],"original mirror paths")
	print("PIZZA REJECT MIRROR ",measures," checks ",checks," failures ",failures)
	game.queue_free()
	for i in 15:await process_frame
	quit(int(failures>0))
