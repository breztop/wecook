extends "res://tests/world34_cloud_lan.gd"

func build_safe()->void:
	safe.clear()
	for x in range(-16,17):
		for z in range(-12,13):
			var p:=at(Vector2i(x,z));var ok:=room.flight._clear(p)
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not room.motion.support(p+d):ok=false
			if room.co_op and p.distance_to(room.cooks[3-actor].position)<.73:ok=false
			if ok:safe[Vector2i(x,z)]=true

func put(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action()
	return await until_done(func():return room.state.slots[id].item==item and room.state.held_item(actor)==Item.EMPTY)

func require(ok:bool,label:String)->bool:
	check(ok,label)
	if not ok:quit(1)
	return ok

func host_flow()->void:
	if not require(await chop(&"fish",Item.FISH,Item.CUT_FISH),"real fish prepared"):return
	if not require(await put(&"steam",Item.CUT_FISH),"real steamer loaded"):return
	if not require(await auto_take(&"plates",Item.PLATE),"finite plate taken"):return
	if not require(await until_done(func():return room.state.slots[&"steam"].item==Item.HOT_STEAMED_FISH,20000),"fish cooked"):return
	if not require(await auto_take(&"steam",Item.STEAMED_FISH_DISH) and await auto_target(&"hatch"),"reachable actual north hatch"):return
	await action()
	if not require(await until_done(func():return room.state.served==1),"actual north hatch accepted first dish"):return
	if not require(await auto_take(&"returns",Item.DIRTY_PLATES) and await put(&"work",Item.DIRTY_PLATES),"real dirty plate passed to south cook"):return
	if not require(await until_done(func():return room.state.plates_washed==1,45000),"south wash authority"):return
	print("WORLD46 LAN HOST actual meal and wash ",room.state.elapsed)

func guest_flow()->void:
	if not require(await until_done(func():return room.state.slots[&"work"].item==Item.DIRTY_PLATES,100000),"replicated handoff"):return
	if not require(await auto_take(&"work",Item.DIRTY_PLATES) and await auto_target(&"sink"),"actual dirty pickup and sink"):return
	await action()
	if not require(await until_done(func():return room.state.in_sink==1),"basin accepted"):return
	await action(room.state.rules.wash_time+.45)
	if not require(await until_done(func():return room.state.plates_washed==1),"actual wash"):return
	print("WORLD46 LAN GUEST actual plate wash ",room.state.elapsed)

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	root.size=Vector2i(1280,720)
	if not await start_lan_level(42, 12000):return
	build_safe()
	if not require(game._level_index==42 and Order.display_number(42)==46 and room.scene_file_path=="res://levels/level_43/kitchen.tscn" and room.networked and room.state.rules.plate_stock==4,"actual formal level and finite dishes"):return
	if host:await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not require(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.clean_plates==4,10000),"both clients agree real meal and stock"):return
	print("WORLD46 LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed," failures ",failures)
	await return_lan_map(42, 1.0)
	await close_lan_game(0.0, 1, .25)
