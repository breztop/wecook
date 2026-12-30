extends "res://tests/world20_lan_flow.gd"
var sampling:=false
var unsupported:=0
var unsupported_visual:=0
var raw_unsupported:=0
var samples:=0
var baseline:=false
var returned:=false
func _process(_delta:float)->bool:
	if sampling:
		# A remote can receive MAP before its timed sample window ends.
		# The old test dereferenced a cleared player array after return.
		if not is_instance_valid(room) or game.lan.world!=room or game.lan.players.size()!=2 or not game.lan._round_live:
			sampling=false
			return false
		var raw:Vector2=game.lan.players[2-actor].pos
		if room.motion.support(Vector3(raw.x,0,raw.y))==null:raw_unsupported+=1
		var peer=room.cooks[3-actor]
		var p:Vector3=peer.position
		var visual:Vector3=peer.avatar.global_position
		if room.motion.support(p)==null:
			unsupported+=1
			print("WARP UNSUPPORTED remote body ",actor," ",p," visual ",visual)
		if room.motion.support(visual)==null:unsupported_visual+=1
		samples+=1
	return false
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2;baseline="--baseline" in args
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	create_timer(45).timeout.connect(func():push_error("world33 presentation watchdog");quit(1))
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=29;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(29));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion
	game.lan.map_entered.connect(func(_data):returned=true)
	check(game._level_index==29 and room.networked,"actual displayed33")
	if not baseline:
		var previous:Vector3=room.cooks[actor].position
		var sample:=Vector3(31.2021,.025,.495147)
		check(room.motion.support(sample)==null,"actual recorded bad sample outside support")
		check(room.motion.presentation_peer_position(room.cooks[actor],sample)==previous,"unsupported sample retains last real supported pose")
		var permitted:Vector3=room.motion.portals[0]+Vector3.UP*.025
		check(room.motion.support(permitted)!=null and room.motion.presentation_peer_position(room.cooks[actor],permitted)==permitted,"valid portal endpoint unchanged")
	await create_timer(.5).timeout;sampling=true
	if host:
		check(await move_rel(motion,Vector3(-3.54,.025,-.59)),"host actual left lane")
		check(await move_rel(motion,Vector3(-4.13,.025,-1.77)),"host portal A approach")
		Input.action_press("move_forward")
		check(await until_done(func():return room.cooks[1].position.x>1),"host actual gate")
		stop_input()
		check(await move_rel(motion,Vector3(4.13,.025,-1.18)),"host clears right gate")
		check(await until_done(func():return room.cooks[2].position.x< -1,15000),"guest actual reverse portal")
	else:
		check(await until_done(func():return room.cooks[1].position.x>3.7,12000),"guest sees host cross")
		check(await move_rel(motion,Vector3(4.13,.025,-1.77)),"guest actual right approach")
		Input.action_press("move_left")
		check(await until_done(func():return room.cooks[2].position.x< -1),"guest actual gate")
		stop_input()
	await create_timer(1.2).timeout;sampling=false
	print("WARP PRESENTATION ",args[0]," unsupported_body=",unsupported," unsupported_visual=",unsupported_visual," raw_unsupported=",raw_unsupported," samples=",samples," failures=",failures)
	check(samples>=60,"actual presentation sampled at least 60 active frames")
	if not baseline:check(unsupported==0 and unsupported_visual==0,"no impossible water pose")
	if host:game._return_to_map()
	else:check(await until_done(func():return returned,12000),"guest receives actual return-to-map event")
	await process_frame
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;quit(int(failures>0))
