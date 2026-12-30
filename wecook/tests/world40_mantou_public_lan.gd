extends "res://tests/world40_mantou_lan.gd"
## Public original floor-plan coordination: each local go() remains the
## real target-centre movement; peers only need to clear the observed lane.
func public_east()->bool:
	var p:Vector3=room.cooks[2].position
	return p.x>4.4 and absf(p.z)<1.1
func public_west()->bool:
	var p:Vector3=room.cooks[1].position
	return p.x< -4.4 and absf(p.z)<1.1

func public_observe(label:String)->void:
	print("MANTOU PUBLIC ",label," role ",actor," t ",room.state.elapsed," served ",room.state.served," staged ",room.state.slots[MANTOU_STAGE].item," proof1 ",room.state.slots[&"proof1"].item," proof2 ",room.state.slots[&"proof2"].item," P1 ",room.cooks[1].position," P2 ",room.cooks[2].position," held1 ",room.state.held_item(1)," held2 ",room.state.held_item(2))

func public_expect(ok:bool,label:String)->bool:
	check(ok,label)
	if not ok:
		public_observe("FAILED "+label)
		quit(1)
	return ok

func host_flow()->void:
	await mantou_lan_knead(&"proof1",&"flour")
	if failures>0:public_observe("first knead failed");quit(1);return
	if not public_expect(await go(MANTOU_WEST),"host clears first proof rack"):return
	if not public_expect(await until_done(func():return room.state.slots[&"proof1"].item==Item.BAO_PROOFED,18000),"actual automatic first proof"):return
	public_observe("host proof1 ready")
	print("MANTOU LAN HOST real proof1 ",room.state.elapsed)
	if not public_expect(await until_done(func():return room.state.served==1 and room.state.slots[MANTOU_STAGE].item==Item.FLOUR and public_east(),65000),"real first service and staged flour, guest clear east region"):return
	public_observe("host first service observed")
	await mantou_lan_knead(&"proof2",MANTOU_STAGE)
	if failures>0:public_observe("staged flour knead failed");quit(1);return
	if not public_expect(await go(MANTOU_WEST),"host clears second proof rack"):return
	if not public_expect(await until_done(func():return room.state.slots[&"proof2"].item==Item.BAO_PROOFED,18000),"actual automatic second proof"):return
	public_observe("host proof2 ready")
	print("MANTOU LAN HOST real proof2 ",room.state.elapsed)

func guest_flow()->void:
	if not public_expect(await until_done(func():return room.state.slots[&"proof1"].item==Item.BAO_PROOFED and public_west(),50000),"actual ripe proof and host clear west region"):return
	public_observe("guest first proof observed")
	if not public_expect(await auto_take(&"flour",Item.FLOUR),"actual guest holds wrong ingredient for proof"):return
	if not public_expect(await auto_target(&"proof1"),"actual guest focus proof1"):return
	if not public_expect(room.state.resolve_hand(actor,&"proof1")==State.HandAction.REJECT and not room.state.can_use(actor,&"proof1"),"actual canonical reject"):return
	game._refresh_hud()
	var hint:Label=game.hud.players[actor-1].get_node("InteractionHint")
	if not public_expect(room.state.action_hint(actor,&"proof1")=="Set down your held item first" and hint.is_visible_in_tree() and hint.text=="Set down your held item first","actual guest HUD matches failed action"):return
	print("MANTOU LAN GUEST ready proof rejection ",hint.text," held ",room.state.held_item(actor))
	await action()
	if not public_expect(room.state.held_item(actor)==Item.FLOUR and room.state.slots[&"proof1"].item==Item.BAO_PROOFED,"actual wrong action refused without inventory mutation"):return
	if not public_expect(await auto_target(&"proof2"),"actual guest focus empty proof2"):return
	if not public_expect(room.state.action_hint(actor,&"proof2")=="Bring the right ingredient" and room.state.resolve_hand(actor,&"proof2")==State.HandAction.REJECT,"actual empty proof correct advice"):return
	await action()
	if not public_expect(room.state.held_item(actor)==Item.FLOUR and room.state.slots[&"proof2"].item==Item.EMPTY,"actual empty proof rejects raw flour"):return
	if not public_expect(await auto_target(MANTOU_STAGE),"actual ordinary counter to free hands"):return
	await action()
	if not public_expect(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[MANTOU_STAGE].item==Item.FLOUR),"actual flour staged for next meal"):return
	public_observe("guest flour staged")
	await mantou_lan_dish(&"proof1",&"steam",1)
	if failures>0:public_observe("first dish failed");quit(1);return
	if not public_expect(await go(MANTOU_EAST),"guest clears second preparation by actual go"):return
	public_observe("guest first east reached")
	if not public_expect(await until_done(func():return room.state.slots[&"proof2"].item==Item.BAO_PROOFED and public_west(),45000),"actual second ripe dough and host clear west region"):return
	public_observe("guest second dough observed")
	await mantou_lan_dish(&"proof2",&"steam_2",2)
	if failures>0:public_observe("second dish failed");quit(1);return
	if not public_expect(await go(MANTOU_EAST),"guest real terminal position by actual go"):return
	public_observe("guest final east reached")

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=36;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(36));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	if not public_expect(game._level_index==36 and room.networked and room.state.rules.auto_plates,"formal display40 automatic plates"):return
	if host:await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not public_expect(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.clean_plates==State.UNLIMITED_DISPLAY and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0,110000),"both real dishes and automatic return"):return
	if host:
		if not public_expect(await until_done(func():return public_east(),16000),"guest actual terminal east region"):return
		await create_timer(.9).timeout
	public_observe("both verified")
	print("MANTOU LAN ",args[0]," served ",room.state.served," auto plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(36),"actual return flag40")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	await create_timer(.25).timeout
	quit(int(failures>0))
