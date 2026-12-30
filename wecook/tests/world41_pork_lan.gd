extends "res://tests/world40_mantou_lan.gd"
const PORK_WEST:=Vector2i(-9,0)
const PORK_EAST:=Vector2i(9,0)
const PORK_STAGE:=&"bench"

func build_safe()->void:
	safe.clear()
	for x in range(-11,12):
		for z in range(-9,6):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if room.motion.support(p+d)==null:ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true

func pork_observe(label:String)->void:
	print("PORK LAN ",label," role ",actor," t ",room.state.elapsed," served ",room.state.served," stage ",room.state.slots[PORK_STAGE].item," P1 ",room.cooks[1].position," P2 ",room.cooks[2].position," held ",room.state.held_item(actor)," clean ",room.state.clean_plates)

func pork_expect(ok:bool,label:String)->bool:
	check(ok,label)
	if not ok:
		pork_observe("FAILED "+label);quit(1)
	return ok

func pork_east()->bool:
	var pos:Vector3=room.cooks[2].position
	return pos.x>4.4 and absf(pos.z)<1.1

func pork_west()->bool:
	var pos:Vector3=room.cooks[1].position
	return pos.x< -4.4 and absf(pos.z)<1.1

func pork_stage(proof:StringName,which:int)->void:
	await mantou_lan_knead(proof,&"flour")
	if failures>0:quit(1);return
	if not pork_expect(await until_done(func():return room.state.slots[proof].item==Item.BAO_PROOFED,18000),"actual proof complete"):return
	if not pork_expect(await auto_take(proof,Item.BAO_PROOFED),"actual proofed dough"):return
	if which==1:
		if not pork_expect(await auto_target(&"roll"),"actual roll table"):return
		await action(State.BAO_ROLL_TIME+.35)
		if not pork_expect(await until_done(func():return room.state.slots[&"roll"].item==Item.BAO_WRAPPER),"actual rolled wrapper"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.BAO_WRAPPER),"actual wrapper taken"):return
	var item:=Item.BAO_WRAPPER if which==1 else Item.BAO_PROOFED
	if not pork_expect(await auto_target(PORK_STAGE),"actual common transfer bench"):return
	await action()
	if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[PORK_STAGE].item==item),"actual staged dough"):return
	if not pork_expect(await go(PORK_WEST),"host real west waiting spot"):return
	pork_observe("host actual dough staged "+str(which))

func pork_guest_hint(steam:StringName,want:String)->bool:
	if not await auto_target(steam):return false
	var hint:Label=game.hud.players[actor-1].get_node("InteractionHint")
	# The normal network rejection toast has a short lifetime. Verify the
	# actual visible contextual HUD after it clears, not a fabricated label.
	var ok:=await until_done(func():
		game._refresh_hud()
		return room.state.action_hint(actor,steam)==want and hint.is_visible_in_tree() and hint.text==want,2600)
	print("PORK LAN GUEST steamer hint ",room.state.action_hint(actor,steam)," HUD ",hint.text," action ",room.state.resolve_hand(actor,steam))
	return ok

# At the middle steamer the usable plate rack is adjacent. Stop directly
# north of the selected steamer, face it with real movement, and require
# stable, live target resolution (not an earlier HUD snapshot) before E.
func pork_stable_reject_focus(steam:StringName)->bool:
	var target:Vector3=room.stations[steam].position
	var cell:=Vector2i(roundi(target.x/.59),roundi((target.z-1.18)/.59))
	if not await go(cell):return false
	Input.action_press("move_back");await create_timer(.055).timeout;stop_input()
	await create_timer(.12).timeout
	var stable:=0
	var deadline:=Time.get_ticks_msec()+1500
	while Time.get_ticks_msec()<deadline:
		var actual:=room.target_for(room.cooks[actor])
		if actual==steam and room.focused.get(actor)==steam and room.state.resolve_hand(actor,steam)==State.HandAction.REJECT:
			stable+=1
			if stable>=6:break
		else:stable=0
		await physics_frame
	print("PORK LAN GUEST stable reject focus ",room.focused.get(actor)," target ",room.target_for(room.cooks[actor])," position ",room.cooks[actor].position," facing ",room.cooks[actor].facing," frames ",stable)
	return stable>=6

func pork_host_trace()->void:
	var previous:=""
	while is_instance_valid(room) and room.state.phase==State.Phase.RUNNING and room.networked:
		var target:=room.target_for(room.cooks[2])
		var held:=room.state.held_item(2)
		if room.state.slots[&"steam"].item in State.BAO_HOT or room.state.slots[&"steam_2"].item in State.BAO_HOT:
			var key:=str(target)+"/"+str(held)
			if key!=previous:
				print("PORK LAN HOST authoritative target ",target," focus ",room.focused.get(2)," position ",room.cooks[2].position," held ",held," clean ",room.state.clean_plates)
				previous=key
		await physics_frame

func pork_guest_dish(which:int,steam:StringName)->void:
	var staged:=Item.BAO_WRAPPER if which==1 else Item.BAO_PROOFED
	if not pork_expect(await auto_take(PORK_STAGE,staged),"actual dough handoff once"):return
	if not pork_expect(await auto_target(&"form"),"actual form station"):return
	await action()
	if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[&"form"].item==staged),"actual dough loaded form"):return
	if which==1:
		if not pork_expect(await auto_take(&"pork",Item.PORK),"actual raw pork"):return
		if not pork_expect(await auto_target(&"prep"),"actual cutting board"):return
		await action(room.state.rules.chop_time+.35)
		if not pork_expect(await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_PORK),"actual pork chopped"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.CUT_PORK),"actual chopped pork taken"):return
		if not pork_expect(await auto_target(&"form"),"actual fill wrapper"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[&"form"].item==Item.RAW_PORK_BAO),"actual filled wrapper"):return
	if not pork_expect(await auto_target(&"form"),"actual shape station"):return
	await action(State.BAO_FORM_TIME+.35)
	if not pork_expect(await until_done(func():return room.state.resolve_hand_plan(actor,&"form").x==State.HandAction.BAO_TRANSFER),"actual form complete"):return
	await action()
	var raw:=Item.RAW_PORK_BAO if which==1 else Item.RAW_MANTOU
	var hot:=Item.HOT_PORK_BAO if which==1 else Item.HOT_MANTOU
	var dish:=Item.PORK_BAO_DISH if which==1 else Item.MANTOU_DISH
	if not pork_expect(await until_done(func():return room.state.held_item(actor)==raw),"actual raw shaped bun"):return
	if not pork_expect(await pork_guest_hint(steam,"Load an empty steamer"),"actual loading HUD"):return
	if not pork_expect(room.state.resolve_hand_plan(actor,steam).y==State.FoodOp.LOAD_APPLIANCE,"actual authoritative load operation"):return
	await action()
	if not pork_expect(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[steam].item==raw),"actual steamed raw bun"):return
	if not pork_expect(await pork_guest_hint(steam,"Steaming · keep plate ready"),"actual cooking HUD"):return
	if not pork_expect(room.state.resolve_hand(actor,steam)==State.HandAction.REJECT,"actual no early pickup"):return
	if not pork_expect(await until_done(func():return room.state.slots[steam].item==hot,18000),"actual cooked bun"):return
	if not pork_expect(await pork_guest_hint(steam,"Take plate for hot bun"),"actual ready bun needs plate HUD"):return
	if not pork_expect(not room.state.can_use(actor,steam),"actual no-plate reject"):return
	if not pork_expect(await pork_stable_reject_focus(steam),"actual stable physical reject focus before pressing E"):return
	print("PORK LAN GUEST reject press before target ",room.target_for(room.cooks[actor])," pos ",room.cooks[actor].position," held ",room.state.held_item(actor)," clean ",room.state.clean_plates)
	await action()
	print("PORK LAN GUEST reject press after target ",room.target_for(room.cooks[actor])," pos ",room.cooks[actor].position," held ",room.state.held_item(actor)," clean ",room.state.clean_plates)
	if not pork_expect(room.state.held_item(actor)==Item.EMPTY and room.state.slots[steam].item==hot,"actual no-plate action unchanged"):return
	if not pork_expect(await auto_take(&"plates",Item.PLATE),"actual finite plate"):return
	if not pork_expect(room.state.clean_plates==3,"one actual finite plate held"):return
	if not pork_expect(await pork_guest_hint(steam,"Add to plate"),"actual original valid plate HUD"):return
	if not pork_expect(await auto_take(steam,dish),"actual plated original recipe"):return
	if not pork_expect(await until_done(func():return room.state.matching_order(dish)>=0,35000),"actual original matching order"):return
	if not pork_expect(await auto_target(&"hatch"),"actual hatch"):return
	await action()
	if not pork_expect(await until_done(func():return room.state.served==which+1 and room.state.clean_plates==4 and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0),"actual served and finite auto plate return"):return
	print("PORK LAN GUEST meal ",which+1," plate returned ",room.state.clean_plates," at ",room.state.elapsed)

func host_flow()->void:
	await pork_stage(&"proof1",0)
	if failures>0:return
	if not pork_expect(await until_done(func():return room.state.served==1 and room.state.slots[PORK_STAGE].item==Item.EMPTY and pork_east(),80000),"actual first service and guest clear region"):return
	pork_observe("host first service confirmed")
	await pork_stage(&"proof2",1)

func guest_flow()->void:
	if not pork_expect(await until_done(func():return room.state.slots[PORK_STAGE].item==Item.BAO_PROOFED and pork_west(),60000),"actual first dough stage and host clear region"):return
	await pork_guest_dish(0,&"steam")
	if failures>0:return
	if not pork_expect(await go(PORK_EAST),"guest actual east wait"):return
	pork_observe("guest first service clear")
	if not pork_expect(await until_done(func():return room.state.slots[PORK_STAGE].item==Item.BAO_WRAPPER and pork_west(),65000),"actual pork wrapper staged and host clear region"):return
	await pork_guest_dish(1,&"steam_2")
	if failures>0:return
	if not pork_expect(await go(PORK_EAST),"guest actual terminal east wait"):return

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=37;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(37));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	if not pork_expect(game._level_index==37 and room.networked and room.state.rules.auto_plates and room.state.rules.plate_stock==4,"formal display41 finite automatic plates"):return
	if host:
		pork_host_trace()
		await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not pork_expect(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.clean_plates==4 and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0,130000),"both actual recipes and finite auto plate return"):return
	if host:
		if not pork_expect(await until_done(func():return pork_east(),16000),"guest actual terminal east region"):return
		await create_timer(.9).timeout
	print("PORK LAN ",args[0]," served ",room.state.served," auto plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(37),"actual return flag41")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	await create_timer(.25).timeout
	quit(int(failures>0))
