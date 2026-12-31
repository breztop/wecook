extends "res://tests/world42_green_lan.gd"
const ROLL_WEST:=Vector2i(-10,0)
const ROLL_EAST:=Vector2i(10,0)
const ROLL_STAGE:=&"bench_2"
const ROLL_RAW:=[Item.RAW_SCALLION_ROLL,Item.RAW_PORK_BAO,Item.RAW_BEEF_CARROT_BAO]
const ROLL_HOT:=[Item.HOT_SCALLION_ROLL,Item.HOT_PORK_BAO,Item.HOT_BEEF_CARROT_BAO]
const ROLL_DISH:=[Item.SCALLION_ROLL_DISH,Item.PORK_BAO_DISH,Item.BEEF_CARROT_BAO_DISH]
var recipes_to_run:Array[int]=[0,1,2]
func build_safe()->void:
	safe.clear()
	for x in range(-13,14):
		for z in range(-7,8):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not room.motion.support(p+d):ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true
func pork_east()->bool:return room.cooks[2].position.distance_to(at(ROLL_EAST))<.4
func pork_west()->bool:return room.cooks[1].position.distance_to(at(ROLL_WEST))<.4
func roll_stage(proof:StringName)->bool:
	await mantou_lan_knead(proof,&"flour")
	if failures>0:return false
	if not await until_done(func():return room.state.slots[proof].item==Item.BAO_PROOFED,18000):return false
	if not await auto_take(proof,Item.BAO_PROOFED) or not await auto_target(&"roll"):return false
	await action(State.BAO_ROLL_TIME+.35)
	if not await until_done(func():return room.state.slots[&"roll"].item==Item.BAO_WRAPPER):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.BAO_WRAPPER):return false
	if not await auto_target(ROLL_STAGE):return false
	await action()
	if not await until_done(func():return room.state.slots[ROLL_STAGE].item==Item.BAO_WRAPPER and room.state.held_item(actor)==Item.EMPTY):return false
	if not await go(ROLL_WEST):return false
	print("ROLL LAN HOST actual wrapper staged ",room.state.elapsed)
	return true
func press_side(side:int)->bool:
	if not await target(&"crimp",Vector2i(0,-2 if side==1 else 2)):return false
	var local:Vector3=room.stations[&"crimp"].to_local(room.cooks[actor].global_position)
	print("ROLL LAN actual side ",side," local ",local," bits ",room.state.slots[&"crimp"].timer," action ",room.state.resolve_hand(actor,&"crimp"))
	return absf(local.z)>absf(local.x) and (local.z<0 if side==1 else local.z>0)
func press_hint(want:String)->bool:
	game._refresh_hud()
	var label:Label=game.hud.players[actor-1].get_node("InteractionHint")
	var pad=game.touch
	print("ROLL LAN PRESS HUD ",actor," ",label.text," touch ",pad.verb if is_instance_valid(pad) else "none"," available ",pad.available if is_instance_valid(pad) else false)
	return room.state.resolve_hand(actor,&"crimp")==State.HandAction.CRIMP and room.state.action_hint(actor,&"crimp")==want and label.is_visible_in_tree() and label.text==want and is_instance_valid(pad) and pad.verb=="Press" and pad.available
func host_flow()->void:
	if not pork_expect(await until_done(func():return pork_east(),15000),"guest starts clear"):return
	for i in recipes_to_run.size():
		var which:=recipes_to_run[i]
		if i>0 and not pork_expect(await until_done(func():return room.state.served==i and pork_east(),100000),"previous real dish and guest clear"):return
		if not pork_expect(await roll_stage(&"proof1" if i%2==0 else &"proof2"),"actual flour to wrapper handoff"):return
		if which==0:continue
		if not pork_expect(await until_done(func():return room.state.slots[&"crimp"].item==ROLL_RAW[which] and int(room.state.slots[&"crimp"].timer)==2 and pork_east(),90000),"actual guest south bit, guest clear"):return
		if not pork_expect(await press_side(1) and press_hint("Press north side"),"actual north side press HUD"):return
		await action()
		if not pork_expect(await until_done(func():return int(room.state.slots[&"crimp"].timer)==3 and room.stations[&"crimp"].crimp_machine.bits==3),"actual second side authoritative bits"):return
		print("ROLL LAN HOST both bits 3 with two real actors ",room.state.elapsed)
		if not pork_expect(await go(ROLL_WEST),"host clears crimp"):return
func guest_fill(which:int)->bool:
	if which==0:return await green_chop(&"onion",&"prep_onion",Item.SPRING_ONION,Item.CUT_SPRING_ONION)
	if which==1:return await green_chop(&"pork",&"prep",Item.PORK,Item.CUT_PORK)
	for i in 2:
		if not await green_chop(&"beef" if i==0 else &"carrot",&"prep",Item.BEEF if i==0 else Item.CARROT,Item.CUT_BEEF if i==0 else Item.CUT_CARROT):return false
		if not await auto_target(&"mixfill"):return false
		await action()
		if not await until_done(func():return room.state.slots[&"mixfill"].item==(Item.CUT_BEEF if i==0 else Item.BEEF_FILL_UNMIXED) and room.state.held_item(actor)==Item.EMPTY):return false
	await action(room.state.rules.mix_time+.35)
	if not await until_done(func():return room.state.slots[&"mixfill"].item==Item.BEEF_FILL):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==Item.BEEF_FILL)
func guest_flow()->void:
	if not pork_expect(await go(ROLL_EAST),"guest clears initial route"):return
	for i in recipes_to_run.size():
		var which:=recipes_to_run[i];var id:=&"form" if which==0 else &"crimp"
		if not pork_expect(await until_done(func():return room.state.slots[ROLL_STAGE].item==Item.BAO_WRAPPER and pork_west(),65000),"actual host wrapper and clear"):return
		if not pork_expect(await auto_take(ROLL_STAGE,Item.BAO_WRAPPER) and await auto_target(id),"actual wrapper handoff and equipment"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[id].item==Item.BAO_WRAPPER and room.state.held_item(actor)==Item.EMPTY),"actual wrapper loaded"):return
		if not pork_expect(await guest_fill(which) and await auto_target(id),"actual real filling"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[id].item==ROLL_RAW[which] and room.state.held_item(actor)==Item.EMPTY),"actual filled wrapper"):return
		if which==0:
			await action(State.BAO_FORM_TIME+.35)
			if not pork_expect(await until_done(func():return room.state.resolve_hand(actor,id)==State.HandAction.BAO_TRANSFER),"actual scallion shaped"):return
		else:
			if not pork_expect(await press_side(2) and press_hint("Press both sides"),"actual guest empty-hand south press button"):return
			await action()
			if not pork_expect(await until_done(func():return int(room.state.slots[id].timer)==2 and room.stations[id].crimp_machine.bits==2),"actual guest south bit and lights"):return
			if not pork_expect(press_hint("Press north side"),"actual guest HUD remaining opposite side"):return
			await action()
			if not pork_expect(int(room.state.slots[id].timer)==2 and room.state.held_item(actor)==Item.EMPTY,"same side repeat does not collect or double count"):return
			if not pork_expect(await go(ROLL_EAST),"guest clears south side"):return
			if not pork_expect(await until_done(func():return int(room.state.slots[id].timer)==3 and pork_west(),25000),"replicated real second side and host clear"):return
			if not pork_expect(await press_side(2),"actual guest returns for ready bun"):return
			game._refresh_hud()
			if not pork_expect(room.state.resolve_hand(actor,id)==State.HandAction.BAO_TRANSFER and game.touch.verb=="Take" and game.touch.available,"ready bun genuinely changes to Take"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==ROLL_RAW[which]),"actual formed recipe"):return
		var steam:=&"steam" if i%2==0 else &"steam_2"
		if not pork_expect(await auto_target(steam),"actual steamer"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==ROLL_RAW[which] and room.state.held_item(actor)==Item.EMPTY),"actual raw loaded"):return
		if not pork_expect(await auto_take(&"plates",Item.PLATE),"actual finite plate"):return
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==ROLL_HOT[which],18000),"actual cooked bun"):return
		if not pork_expect(await auto_take(steam,ROLL_DISH[which]),"actual plated recipe"):return
		if not pork_expect(await until_done(func():return room.state.matching_order(ROLL_DISH[which])>=0,35000),"actual matching original ticket"):return
		if not pork_expect(await auto_target(&"hatch"),"actual serving hatch"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.served==i+1 and room.state.clean_plates==4 and room.state.plates_washed==0 and room.state.food_burned==0),"actual service finite auto plates"):return
		print("ROLL LAN GUEST meal ",which," served ",i+1," clean ",room.state.clean_plates," elapsed ",room.state.elapsed)
		if not pork_expect(await go(ROLL_EAST),"actual east waiting"):return
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	if "--one-crimp" in args:recipes_to_run=[1]
	root.size=Vector2i(1200,675)
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=40;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(40));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	if not pork_expect(game._level_index==40 and room.networked and room.state.rules.crimp_required and room.state.rules.plate_stock==4,"formal display44"):return
	if host:await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not pork_expect(await until_done(func():return is_instance_valid(room) and room.state.served==recipes_to_run.size() and room.state.clean_plates==4 and room.state.plates_washed==0,260000),"actual all selected recipes and plates"):return
	if host:
		if not pork_expect(await until_done(func():return pork_east(),15000),"guest terminal clear"):return
		await create_timer(.9).timeout
	print("ROLL LAN ",args[0]," served ",room.state.served," plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(40),"actual return display44")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await create_timer(.25).timeout
	quit(int(failures>0))
