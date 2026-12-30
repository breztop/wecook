extends "res://tests/world34_cloud_lan.gd"
const MANTOU_WEST:=Vector2i(-9,0)
const MANTOU_EAST:=Vector2i(9,0)
const MANTOU_STAGE:=&"bench_3"

func build_safe()->void:
	safe.clear()
	for x in range(-11,12):
		for z in range(-5,6):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if room.motion.support(p+d)==null:ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true

func mantou_lan_knead(proof:StringName,stock:StringName)->void:
	check(await auto_take(stock,Item.FLOUR),"actual flour acquired")
	check(await auto_target(&"mix"),"actual kneader focus")
	await action(room.state.rules.mix_time+.35)
	check(await until_done(func():return room.state.slots[&"mix"].item==Item.BAO_KNEADED),"actual hold kneads real flour")
	await action();check(await until_done(func():return room.state.held_item(actor)==Item.BAO_KNEADED),"actual kneaded dough taken")
	check(await auto_target(proof),"actual proof rack");await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[proof].item==Item.BAO_KNEADED),"actual kneaded dough placed")

func mantou_lan_dish(proof:StringName,steam:StringName,index:int)->void:
	check(await auto_take(proof,Item.BAO_PROOFED),"actual risen dough picked once")
	check(await auto_target(&"form"),"actual form station")
	await action(State.BAO_FORM_TIME+.35)
	check(await until_done(func():return room.state.resolve_hand_plan(actor,&"form").x==State.HandAction.BAO_TRANSFER),"actual form hold finished")
	await action();check(await until_done(func():return room.state.held_item(actor)==Item.RAW_MANTOU),"actual shaped mantou")
	check(await auto_target(steam),"actual steam station");await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[steam].item==Item.RAW_MANTOU),"actual raw bun loaded")
	check(await auto_take(&"plates",Item.PLATE),"actual unlimited plate")
	check(await until_done(func():return room.state.slots[steam].item==Item.HOT_MANTOU,18000),"actual hot mantou")
	check(await auto_take(steam,Item.MANTOU_DISH),"actual plated mantou")
	check(await until_done(func():return room.state.matching_order(Item.MANTOU_DISH)>=0,35000),"actual original ticket")
	check(await auto_target(&"hatch"),"actual hatch");await action()
	check(await until_done(func():return room.state.served==index and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.clean_plates==State.UNLIMITED_DISPLAY and room.state.plates_washed==0),"actual automatic plate returned without washing")
	print("MANTOU LAN GUEST meal ",index," returned unlimited plate at ",room.state.elapsed)

func host_flow()->void:
	await mantou_lan_knead(&"proof1",&"flour")
	check(await go(MANTOU_WEST),"host clears first proof rack")
	check(await until_done(func():return room.state.slots[&"proof1"].item==Item.BAO_PROOFED,18000),"actual automatic first proof")
	print("MANTOU LAN HOST real proof1 ",room.state.elapsed)
	check(await until_done(func():return room.state.served==1 and room.state.slots[MANTOU_STAGE].item==Item.FLOUR and room.cooks[2].position.distance_to(at(MANTOU_EAST))<.36,65000),"real first service and staged flour")
	await mantou_lan_knead(&"proof2",MANTOU_STAGE)
	check(await go(MANTOU_WEST),"host clears second proof rack")
	check(await until_done(func():return room.state.slots[&"proof2"].item==Item.BAO_PROOFED,18000),"actual automatic second proof")
	print("MANTOU LAN HOST real proof2 ",room.state.elapsed)

func guest_flow()->void:
	check(await until_done(func():return room.state.slots[&"proof1"].item==Item.BAO_PROOFED and room.cooks[1].position.distance_to(at(MANTOU_WEST))<.36,50000),"actual ripe proof and host clear")
	check(await auto_take(&"flour",Item.FLOUR),"actual guest holds wrong ingredient for proof")
	check(await auto_target(&"proof1"),"actual guest focus proof1")
	check(room.state.resolve_hand(actor,&"proof1")==State.HandAction.REJECT and not room.state.can_use(actor,&"proof1"),"actual canonical reject")
	game._refresh_hud()
	var hint:Label=game.hud.players[actor-1].get_node("InteractionHint")
	check(room.state.action_hint(actor,&"proof1")=="Set down your held item first" and hint.is_visible_in_tree() and hint.text=="Set down your held item first","actual guest HUD matches failed action")
	print("MANTOU LAN GUEST ready proof rejection ",hint.text," held ",room.state.held_item(actor))
	await action()
	check(room.state.held_item(actor)==Item.FLOUR and room.state.slots[&"proof1"].item==Item.BAO_PROOFED,"actual wrong action refused without inventory mutation")
	check(await auto_target(&"proof2"),"actual guest focus empty proof2")
	check(room.state.action_hint(actor,&"proof2")=="Bring the right ingredient" and room.state.resolve_hand(actor,&"proof2")==State.HandAction.REJECT,"actual empty proof correct advice")
	await action()
	check(room.state.held_item(actor)==Item.FLOUR and room.state.slots[&"proof2"].item==Item.EMPTY,"actual empty proof rejects raw flour")
	check(await auto_target(MANTOU_STAGE),"actual ordinary counter to free hands");await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[MANTOU_STAGE].item==Item.FLOUR),"actual flour staged for next meal")
	await mantou_lan_dish(&"proof1",&"steam",1)
	check(await go(MANTOU_EAST),"guest clears second preparation")
	check(await until_done(func():return room.state.slots[&"proof2"].item==Item.BAO_PROOFED and room.cooks[1].position.distance_to(at(MANTOU_WEST))<.36,45000),"actual second ripe dough")
	await mantou_lan_dish(&"proof2",&"steam_2",2)
	check(await go(MANTOU_EAST),"guest real terminal position")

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
	room=game.kitchen;motion=room.motion;build_safe();check(game._level_index==36 and room.networked and room.state.rules.auto_plates,"formal display40 automatic plates")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.clean_plates==State.UNLIMITED_DISPLAY and room.state.awaiting_pickup==0 and room.state.in_sink==0 and room.state.plates_washed==0,110000),"both real dishes and automatic return")
	if host:
		check(await until_done(func():return room.cooks[2].position.distance_to(at(MANTOU_EAST))<.36,16000),"guest real terminal location")
		await create_timer(.9).timeout
	print("MANTOU LAN ",args[0]," served ",room.state.served," auto plates ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(36),"actual return flag40")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame
	await create_timer(.25).timeout
	quit(int(failures>0))
