extends "res://tests/world28_reef_lan.gd"
## Real first-world movement; do not inject old hardcoded station positions
## or begin in online lobby during a LAN test.
func build_safe()->void:
	safe.clear()
	var q:=PhysicsShapeQueryParameters3D.new()
	var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.13
	q.shape=cap;q.collision_mask=1
	for x in range(-13,14):
		for z in range(-8,9):
			var p:=at(Vector2i(x,z))
			if absf(p.x)>room.bounds.x-.3 or absf(p.z)>room.bounds.y-.3:continue
			if p.distance_to(room.cooks[3-actor].position)<.72:continue
			q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.59,p.z))
			if not room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
			safe[Vector2i(x,z)]=true

func auto_target(id:StringName)->bool:
	build_safe()
	var st:Game.Kitchen.Station=room.stations[id]
	var cells:Array=[]
	for cell in safe:
		if st.horizontal_offset(at(cell)).length()<=room.REACH-.03:cells.append(cell)
	cells.sort_custom(func(a,b):return at(a).distance_to(room.cooks[actor].position)<at(b).distance_to(room.cooks[actor].position))
	for cell in cells:
		if await target(id,cell):return true
	print("FIRST TARGET FAIL ",id," at ",room.cooks[actor].position);return false

func act_take(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==item)

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=0;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(0));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual level1 start");quit(1);return
	room=game.kitchen;motion=room.get_node("World");build_safe()
	check(game._level_index==0 and room.networked and room.state.rules.auto_plates,"actual ordinary old-range kitchen")
	if not host:
		check(await act_take(&"fish",Item.FISH),"guest real fish stock")
		check(await auto_target(&"prep"),"guest walks to actual current chopping board")
		await action(room.state.rules.chop_time+.4)
		check(await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_FISH),"actual guest cut fish")
		await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_FISH),"guest picks real cut fish")
		check(await act_take(&"plates",Item.FISH_PLATE),"guest real finite plate")
		check(await auto_target(&"hatch"),"guest actual service counter")
		await action();check(await until_done(func():return room.state.served==1),"guest real sashimi service")
	check(await until_done(func():return room.state.served==1 and room.state.clean_plates==2,50000),"both see actual service and returned auto plate")
	var p:Vector3=room.cooks[2].position;var raw:Vector2=game.lan.players[1].pos
	check(absf(p.x)<8 and absf(p.z)<5 and Vector2(p.x,p.z).distance_to(raw)<.2,"old-range actual body and raw position agree")
	print("FIRST WORLD LAN ",args[0]," served=",room.state.served," clean=",room.state.clean_plates," elapsed=",room.state.elapsed," pos=",p," raw=",raw," failures=",failures)
	if host:await create_timer(.7).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(0),"actual same room return")
	await create_timer(.9).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;quit(int(failures>0))
