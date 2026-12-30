extends "res://tests/world42_green_lan.gd"
const CITY_STAGE:=&"bench_2"
const CITY_WEST:=Vector2i(-12,0)
const CITY_EAST:=Vector2i(10,0)
const CITY_RAW:=[Item.RAW_GREEN_BAO,Item.RAW_BEEF_CARROT_BAO,Item.RAW_SHRIMP_BAO]
const CITY_HOT:=[Item.HOT_GREEN_BAO,Item.HOT_BEEF_CARROT_BAO,Item.HOT_SHRIMP_BAO]
const CITY_DISH:=[Item.GREEN_BAO_DISH,Item.BEEF_CARROT_BAO_DISH,Item.SHRIMP_BAO_DISH]
var city_alert_seen:=false
func pork_observe(label:String)->void:
	print("CITY LAN ",label," role ",actor," t ",room.state.elapsed," served ",room.state.served," stage ",room.state.slots[CITY_STAGE].item," P1 ",room.cooks[1].position," P2 ",room.cooks[2].position," held ",room.state.held_item(actor)," clean ",room.state.clean_plates)
func pork_west()->bool:
	var pos:Vector3=room.cooks[1].position
	return pos.x< -6.0 and absf(pos.z)<1.1
func city_host_trace()->void:
	var last:=0
	while is_instance_valid(room) and room.state.phase==State.Phase.RUNNING and room.networked:
		var slot:State.Slot=room.state.slots[&"steam"]
		if last!=slot.item:
			print("CITY LAN HOST actual steam ",slot.item," elapsed ",room.state.elapsed)
			last=slot.item
		if not city_alert_seen and slot.item==Item.HOT_GREEN_BAO:
			var left:=room.state.rules.steam_time+room.state.rules.burn_grace-slot.timer
			if left<=3 and left>0 and is_instance_valid(game.touch):
				game._refresh_hud()
				var point:=room.camera.unproject_position(room.stations[&"steam"].item_view.global_position)
				if game.touch.danger.is_equal_approx(point) and not Rect2(Vector2(12,106),game.touch.size-Vector2(24,200)).has_point(point):
					city_alert_seen=true
					print("CITY LAN HOST real offscreen arrow ",game.touch.danger," left ",left," pos ",room.cooks[1].position," elapsed ",room.state.elapsed)
		await physics_frame
func city_stage(proof:StringName)->bool:
	await mantou_lan_knead(proof,&"flour")
	if failures>0:return false
	if not await until_done(func():return room.state.slots[proof].item==Item.BAO_PROOFED,18000):return false
	if not await auto_take(proof,Item.BAO_PROOFED) or not await auto_target(&"roll"):return false
	await action(State.BAO_ROLL_TIME+.35)
	if not await until_done(func():return room.state.slots[&"roll"].item==Item.BAO_WRAPPER):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.BAO_WRAPPER):return false
	if not await auto_target(CITY_STAGE):return false
	await action()
	if not await until_done(func():return room.state.slots[CITY_STAGE].item==Item.BAO_WRAPPER and room.state.held_item(actor)==Item.EMPTY):return false
	if not await go(CITY_WEST):return false
	pork_observe("actual host wrapper staged")
	return true
func host_flow()->void:
	if not pork_expect(await until_done(func():return pork_east(),25000),"guest actual bridge preflight clears east"):return
	for i in 3:
		if i>0 and not pork_expect(await until_done(func():return room.state.served==i and pork_east(),90000),"prior real service and guest clear"):return
		if not pork_expect(await city_stage(&"proof1" if i%2==0 else &"proof2"),"actual host wrapper"):return
func city_ingredient(which:int)->bool:
	if which==2:return await green_chop(&"shrimp",&"prep2",Item.SHRIMP,Item.CUT_SHRIMP)
	var first:=&"bok" if which==0 else &"beef"
	var second:=&"mush" if which==0 else &"carrot"
	var raw_first:=Item.BOK_CHOY if which==0 else Item.BEEF
	var raw_second:=Item.MUSHROOM if which==0 else Item.CARROT
	var cut_first:=Item.CUT_BOK_CHOY if which==0 else Item.CUT_BEEF
	var cut_second:=Item.CUT_MUSHROOM if which==0 else Item.CUT_CARROT
	var board:=&"prep" if which==0 else &"prep2"
	if not await green_chop(first,board,raw_first,cut_first) or not await auto_target(&"mixfill"):return false
	await action()
	if not await until_done(func():return room.state.slots[&"mixfill"].item==cut_first and room.state.held_item(actor)==Item.EMPTY):return false
	if not await green_chop(second,board,raw_second,cut_second) or not await auto_target(&"mixfill"):return false
	await action()
	var unmixed:=Item.GREEN_FILL_UNMIXED if which==0 else Item.BEEF_FILL_UNMIXED
	var ready:=Item.GREEN_FILL if which==0 else Item.BEEF_FILL
	if not await until_done(func():return room.state.slots[&"mixfill"].item==unmixed and room.state.held_item(actor)==Item.EMPTY):return false
	await action(room.state.rules.mix_time+.35)
	if not await until_done(func():return room.state.slots[&"mixfill"].item==ready):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==ready)
func city_cross()->bool:
	# Walk both literal bridge centre coordinates via their entrances.
	for c in [Vector2i(6,-2),Vector2i(0,-2),Vector2i(-6,-2),Vector2i(-6,2),Vector2i(0,2),Vector2i(6,2),CITY_EAST]:
		if not await go(c):return false
		if room.fallen(actor):return false
		print("CITY LAN GUEST bridge waypoint ",c," actual ",room.cooks[actor].position," elapsed ",room.state.elapsed)
	return true
func guest_flow()->void:
	if not pork_expect(await city_cross(),"actual both bridges traversed"):return
	for i in 3:
		if not pork_expect(await until_done(func():return room.state.slots[CITY_STAGE].item==Item.BAO_WRAPPER and pork_west(),65000),"actual wrapper staged and host clear"):return
		if not pork_expect(await auto_take(CITY_STAGE,Item.BAO_WRAPPER) and await auto_target(&"form"),"actual wrapper handoff and form"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[&"form"].item==Item.BAO_WRAPPER and room.state.held_item(actor)==Item.EMPTY),"actual wrapper loaded"):return
		if not pork_expect(await city_ingredient(i),"actual original filling recipe "+str(i)):return
		if not pork_expect(await auto_target(&"form"),"actual filling station"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[&"form"].item==CITY_RAW[i] and room.state.held_item(actor)==Item.EMPTY),"actual filled wrapper"):return
		await action(State.BAO_FORM_TIME+.35)
		if not pork_expect(await until_done(func():return room.state.resolve_hand(actor,&"form")==State.HandAction.BAO_TRANSFER),"actual shaped bun"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==CITY_RAW[i]),"actual raw recipe"):return
		var steam:=&"steam" if i%2==0 else &"steam_2"
		if not pork_expect(await auto_target(steam),"actual steamer"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==CITY_RAW[i] and room.state.held_item(actor)==Item.EMPTY),"actual raw loaded"):return
		if not pork_expect(await auto_take(&"plates",Item.PLATE),"actual finite plate"):return
		if not pork_expect(await until_done(func():return room.state.slots[steam].item==CITY_HOT[i],18000),"actual cooked bun"):return
		if not pork_expect(await auto_target(steam),"actual plate rescue focus"):return
		if i==0:
			if not pork_expect(await until_done(func():return room.state.rules.steam_time+room.state.rules.burn_grace-room.state.slots[steam].timer<=2.5,30000),"actual urgent countdown"):return
			print("CITY LAN GUEST actual rescue deadline ",room.state.rules.steam_time+room.state.rules.burn_grace-room.state.slots[steam].timer)
		await action()
		if not pork_expect(await until_done(func():return room.state.held_item(actor)==CITY_DISH[i]),"actual plate rescue / cooked recipe"):return
		if not pork_expect(await until_done(func():return room.state.matching_order(CITY_DISH[i])>=0,35000),"actual matching original ticket"):return
		if not pork_expect(await auto_target(&"hatch"),"actual serving hatch"):return
		await action()
		if not pork_expect(await until_done(func():return room.state.served==i+1 and room.state.clean_plates==4 and room.state.plates_washed==0 and room.state.awaiting_pickup==0 and room.state.food_burned==0),"actual served and finite plates no burnt rescue"):return
		print("CITY LAN GUEST meal ",i+1," auto plates ",room.state.clean_plates," elapsed ",room.state.elapsed)
		if not pork_expect(await go(CITY_EAST),"actual east waiting region"):return
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	root.size=Vector2i(1200,675)
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=39;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(39));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	if not pork_expect(game._level_index==39 and room.networked and room.state.rules.auto_plates and room.state.rules.plate_stock==4,"formal display43 finite automatic plates"):return
	if host:
		room.set_view(1);room.set_zoom(0)
		city_host_trace()
		await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not pork_expect(await until_done(func():return is_instance_valid(room) and room.state.served==3 and room.state.clean_plates==4 and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0,210000),"all three actual recipes and finite auto plate return"):return
	if host:
		if not pork_expect(city_alert_seen,"actual host offscreen steam alert observed"):return
		if not pork_expect(await until_done(func():return pork_east(),16000),"guest actual terminal east region"):return
		await create_timer(.9).timeout
	print("CITY LAN ",args[0]," served ",room.state.served," auto plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(39),"actual return flag43")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	await create_timer(.25).timeout
	quit(int(failures>0))
