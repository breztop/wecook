extends "res://tests/world41_pork_lan.gd"
const GREEN_WEST:=Vector2i(-10,0)
const GREEN_EAST:=Vector2i(10,0)
func build_safe()->void:
	safe.clear()
	for x in range(-16,17):
		for z in range(-12,10):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if room.motion.support(p+d)==null:ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true
# Exercise the actual mobile control event path for guest operations.
# Host retains ordinary keyboard actions; guest movement remains keyboard.
func action(wait:=.12):
	if actor!=2 or not is_instance_valid(game.touch):
		await super.action(wait);return
	var event:=InputEventScreenTouch.new()
	event.index=1;event.position=game.touch.buttons[&"use_station"];event.pressed=true
	root.push_input(event,true)
	await create_timer(wait).timeout
	event=InputEventScreenTouch.new()
	event.index=1;event.position=game.touch.buttons[&"use_station"];event.pressed=false
	root.push_input(event,true)
	await create_timer(.20).timeout
func green_host_trace()->void:
	var previous:=""
	while is_instance_valid(room) and room.state.phase==State.Phase.RUNNING and room.networked:
		var slot:State.Slot=room.state.slots[&"mixfill"]
		var key:=str(slot.item)+"/"+str(room.state.held_item(2))
		if key!=previous and (slot.item!=Item.EMPTY or room.state.held_item(2) in [Item.CUT_BOK_CHOY,Item.CUT_MUSHROOM,Item.GREEN_FILL]):
			print("GREEN LAN HOST authoritative filling ",slot.item," held ",room.state.held_item(2)," target ",room.target_for(room.cooks[2])," elapsed ",room.state.elapsed)
			previous=key
		await physics_frame
func host_flow()->void:
	for i in 2:
		if i>0 and not pork_expect(await until_done(func():return room.state.served==1 and pork_east(),75000),"actual first service and guest clear"):return
		await pork_stage(&"proof1" if i==0 else &"proof2",1)
		if failures>0:return
func green_chop(stock:StringName,board:StringName,raw:int,cut:int)->bool:
	if not await auto_take(stock,raw) or not await auto_target(board):return false
	await action(room.state.rules.chop_time+.35)
	if not await until_done(func():return room.state.slots[board].item==cut):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==cut)
func green_fill()->bool:
	if not await green_chop(&"bok",&"prep2",Item.BOK_CHOY,Item.CUT_BOK_CHOY):return false
	if not await auto_target(&"mixfill"):return false
	await action()
	if not await until_done(func():return room.state.slots[&"mixfill"].item==Item.CUT_BOK_CHOY and room.state.held_item(actor)==Item.EMPTY):return false
	if not await green_chop(&"mush",&"prep2",Item.MUSHROOM,Item.CUT_MUSHROOM):return false
	if not await auto_target(&"mixfill"):return false
	var hint:Label=game.hud.players[actor-1].get_node("InteractionHint")
	game._refresh_hud()
	var plan:=room.state.resolve_hand_plan(actor,&"mixfill")
	print("GREEN LAN GUEST pair plan ",plan," hint ",hint.text)
	if not pork_expect(plan.x==State.HandAction.BAO_TRANSFER and room.state.action_hint(actor,&"mixfill")=="Add matching filling" and hint.text=="Add matching filling" and hint.is_visible_in_tree(),"actual guest matching HUD"):return false
	await action()
	if not await until_done(func():return room.state.slots[&"mixfill"].item==Item.GREEN_FILL_UNMIXED and room.state.held_item(actor)==Item.EMPTY):return false
	game._refresh_hud()
	print("GREEN LAN GUEST stuffing hold ",room.state.resolve_hand(actor,&"mixfill")," button ",game.touch.verb if is_instance_valid(game.touch) else "NONE")
	if not pork_expect(room.state.resolve_hand(actor,&"mixfill")==State.HandAction.HOLD and room.state.touch_action_label(actor,&"mixfill")=="Mix" and is_instance_valid(game.touch) and game.touch.verb=="Mix" and game.touch.available,"actual guest shared touch stuffing verb"):return false
	await action(room.state.rules.mix_time+.35)
	if not await until_done(func():return room.state.slots[&"mixfill"].item==Item.GREEN_FILL):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==Item.GREEN_FILL)
func guest_flow()->void:
	for i in 2:
		if not pork_expect(await until_done(func():return room.state.slots[PORK_STAGE].item==Item.BAO_WRAPPER and pork_west(),65000),"actual wrapper and host clear"):return
		if not pork_expect(await auto_take(PORK_STAGE,Item.BAO_WRAPPER),"actual wrapper handed off"):return
		if not pork_expect(await auto_target(&"form"),"actual form target"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[&"form"].item==Item.BAO_WRAPPER and room.state.held_item(actor)==Item.EMPTY),"actual wrapper loaded"):return
		if i==0:
			if not pork_expect(await green_chop(&"pork",&"prep",Item.PORK,Item.CUT_PORK),"actual pork filling"):return
		else:
			if not pork_expect(await green_fill(),"actual green filling mixed"):return
		if not pork_expect(await auto_target(&"form"),"actual add filling"):return
		await action()
		var raw:=Item.RAW_PORK_BAO if i==0 else Item.RAW_GREEN_BAO
		if not pork_expect(await until_done(func():return room.state.slots[&"form"].item==raw and room.state.held_item(actor)==Item.EMPTY),"actual filled wrapper"):return
		await action(State.BAO_FORM_TIME+.35)
		if not pork_expect(await until_done(func():return room.state.resolve_hand(actor,&"form")==State.HandAction.BAO_TRANSFER),"actual shaped bun ready"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==raw),"actual shaped raw bun"):return
		var steam:=&"steam" if i==0 else &"steam_2"
		if not pork_expect(await auto_target(steam),"actual steam target"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==raw and room.state.held_item(actor)==Item.EMPTY),"actual steam loaded"):return
		if not pork_expect(await auto_take(&"plates",Item.PLATE),"actual finite plate"):return
		var hot:=Item.HOT_PORK_BAO if i==0 else Item.HOT_GREEN_BAO
		var dish:=Item.PORK_BAO_DISH if i==0 else Item.GREEN_BAO_DISH
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==hot,18000),"actual steamed bun"):return
		if not pork_expect(await auto_take(steam,dish),"actual plated recipe"):return
		if not pork_expect(await until_done(func():return room.state.matching_order(dish)>=0,35000),"actual matching ticket"):return
		if not pork_expect(await auto_target(&"hatch"),"actual serving hatch"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.served==i+1 and room.state.clean_plates==4 and room.state.plates_washed==0 and room.state.awaiting_pickup==0),"actual service and four auto plates"):return
		print("GREEN LAN GUEST meal ",i+1," auto plates ",room.state.clean_plates," elapsed ",room.state.elapsed)
		if not pork_expect(await go(GREEN_EAST),"actual east clear region"):return
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=41;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(41));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	if not pork_expect(game._level_index==41 and room.networked and room.state.rules.auto_plates and room.state.rules.plate_stock==4,"formal display45 finite automatic plates"):return
	if host:
		green_host_trace()
		await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not pork_expect(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.clean_plates==4 and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0,130000),"both actual recipes and finite auto plate return"):return
	if host:
		if not pork_expect(await until_done(func():return pork_east(),16000),"guest actual terminal east region"):return
		await create_timer(.9).timeout
	print("GREEN LAN ",args[0]," served ",room.state.served," auto plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(41),"actual return flag45")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	await create_timer(.25).timeout
	quit(int(failures>0))
