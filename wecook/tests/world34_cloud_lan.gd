extends "res://tests/world28_reef_lan.gd"
const BATTER:=[Item.RAW_HONEY_CAKE,Item.RAW_COCOA_CAKE]
const COOKED:=[Item.HOT_HONEY_CAKE,Item.HOT_COCOA_CAKE]
const SERVED:=[Item.HONEY_CAKE_DISH,Item.COCOA_CAKE_DISH]
const WEST:=Vector2i(-14,-1)
const EAST:=Vector2i(14,-1)
func build_safe()->void:
	safe.clear()
	for x in range(-18,19):
		for z in range(-10,11):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not motion.support(p+d):ok=false
			# Avoid the burner core, but keep edge routes; the original fire
			# remains active and can repel either chef.
			for fire in motion.fires:
				if fire.area().grow(-.10).has_point(Vector2(p.x,p.z)):ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true
func go(cell:Vector2i)->bool:
	for retry in 3:
		build_safe()
		if await super.go(cell):return true
		await create_timer(.6).timeout
	return false
func auto_target(id:StringName)->bool:
	build_safe();var st=room.stations[id];var candidates:Array=[]
	for cell in safe:
		var p:=at(cell)
		if st.horizontal_offset(p).length()<=room.REACH-.05 and p.distance_to(room.cooks[3-actor].position)>.76:candidates.append(cell)
	candidates.sort_custom(func(a,b):return at(a).distance_to(room.cooks[actor].position)<at(b).distance_to(room.cooks[actor].position))
	for cell in candidates:
		if await target(id,cell):return true
	print("CLOUD TARGET FAIL ",actor," ",id," at ",room.cooks[actor].position);return false
func auto_take(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action();return await until_done(func():return room.state.held_item(actor)==item)
func put_mixer()->bool:
	if not await auto_target(&"mixer"):return false
	await action();return await until_done(func():return room.state.held_item(actor)==Item.EMPTY)
func chop(id:StringName,raw:int,cut:int)->bool:
	if not await auto_take(id,raw) or not await auto_target(&"prep"):return false
	await action(room.state.rules.chop_time+.35)
	if not await until_done(func():return room.state.slots[&"prep"].item==cut):return false
	await action();return await until_done(func():return room.state.held_item(actor)==cut)
func host_flow()->void:
	check(await until_done(func():return room.cooks[2].position.x>7.4 and room.state.held_item(2)==Item.EMPTY and room.flight.food.parcels.is_empty(),50000),"guest actual Q preflight completed and clear")
	print("CLOUD LAN HOST authoritative guest empty ",room.state.held_item(2)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	for i in 2:
		check(await until_done(func():return room.state.plates_washed>=i and room.cooks[2].position.x>7.4,70000),"prior plate and guest clear")
		check(await auto_take(&"flour",Item.FLOUR) and await put_mixer(),"real flour in mixer")
		check(await chop(&"honey",Item.HONEY,Item.CUT_HONEY) and await put_mixer(),"real honey cut and mixed")
		if i==1:check(await chop(&"chocolate",Item.CHOCOLATE,Item.CUT_CHOCOLATE) and await put_mixer(),"real cocoa cut and mixed")
		check(await auto_take(&"egg",Item.EGG) and await put_mixer(),"actual final egg")
		check(await until_done(func():return room.state.slots[&"mixer"].item==BATTER[i],15000),"actual complete batter mixed")
		check(await auto_take(&"mixer",BATTER[i]),"real reusable bowl batter")
		check(await auto_target(&"bench_6"),"actual original belt input");await action()
		check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and (room.state.slots[&"bench_6"].item==BATTER[i] or room.state.slots[&"bench_10"].item==BATTER[i])),"actual belt accepts batter")
		check(await go(WEST),"host clears shared oven route")
		print("CLOUD LAN HOST real belt ",i," at ",room.state.elapsed)
func guest_flow()->void:
	check(await auto_take(&"flour",Item.FLOUR),"guest real flour for hazard test")
	check(await go(Vector2i(-16,-1)),"guest walks actual outer cloud wing")
	Input.action_press("move_back");await create_timer(.075).timeout;stop_input();await create_timer(.08).timeout
	Input.action_press("throw_food")
	check(await until_done(func():return room.flight.dots.has(actor) and room.flight.water_risk[actor]),"guest real Q red cloud warning")
	if room.flight.dots.has(actor):check(room.flight.dots[actor].get_child(9).material_override.albedo_color==Color("#ff6659"),"guest actual red ring")
	print("CLOUD LAN GUEST Q risk ",room.flight.water_risk[actor]," aim ",room.flight.aim_axes[actor]," position ",room.cooks[actor].position)
	Input.action_release("throw_food")
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.flight.food.parcels.is_empty()),"actual host throw loss replicated")
	print("CLOUD LAN GUEST replicated loss ",room.state.held_item(actor)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	check(await go(EAST),"guest clears initial path")
	for i in 2:
		check(await until_done(func():return room.state.slots[&"bench_10"].item==BATTER[i] and room.cooks[1].position.x< -7.0,70000),"real conveyor output and host clear")
		check(await auto_take(&"bench_10",BATTER[i]),"guest gets one belt batter")
		check(await auto_target(&"oven"),"actual oven");await action()
		check(await until_done(func():return room.state.slots[&"oven"].item==BATTER[i] and room.state.held_item(actor)==Item.BOWL),"oven actual batter and reusable bowl")
		check(await put_mixer(),"real bowl returned")
		check(await auto_take(&"plates",Item.PLATE),"real finite plate")
		check(await until_done(func():return room.state.slots[&"oven"].item==COOKED[i],15000),"actual bake ready")
		check(await auto_take(&"oven",SERVED[i]),"actual plated cake")
		check(await until_done(func():return room.state.matching_order(SERVED[i])>=0,30000),"actual released order")
		check(await auto_target(&"hatch"),"actual service wing");await action()
		check(await until_done(func():return room.state.served==i+1),"real service")
		check(await auto_take(&"returns",Item.DIRTY_PLATES),"actual dirty plate")
		check(await auto_target(&"sink"),"actual shared sink");await action()
		check(await until_done(func():return room.state.in_sink==1),"actual basin loaded")
		await action(room.state.rules.wash_time+.5)
		check(await until_done(func():return room.state.plates_washed==i+1 and room.state.clean_plates==4),"real four plates conserved")
		print("CLOUD LAN GUEST meal ",i+1," washed ",room.state.plates_washed," at ",room.state.elapsed)
		check(await go(EAST),"guest clears host route")
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=30;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(30));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe();check(game._level_index==30 and room.networked,"formal display34")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.plates_washed==2 and room.state.clean_plates==4,100000),"both real two cakes and washes")
	if host:
		check(await until_done(func():return room.cooks[2].position.distance_to(at(EAST))<.36,16000),"guest real terminal safe position")
		await create_timer(.9).timeout
	print("CLOUD LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed," failures ",failures)
	if host:game._return_to_map()
	else:await game.lan.map_entered
	await process_frame;check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(30),"actual return flag34")
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;quit(int(failures>0))
