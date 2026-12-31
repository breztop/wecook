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
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	var sushi:bool="--sushi" in args
	var plate_lesson:bool="--plate-lesson" in args
	var level_id:=44 if plate_lesson else (1 if sushi else 0)
	if not await start_lan_level(level_id):return
	motion=room.get_node("World");build_safe()
	check(game._level_index==level_id and room.networked and room.state.rules.auto_plates!=plate_lesson,"actual normal or teaching kitchen")
	var panel:=game.hud.get_node("Layout/LessonCoach")
	game._refresh_hud()
	if plate_lesson:
		check(panel.visible and panel.get_node("Text").text.begins_with("1/2"),"actual teaching HUD")
		if not host:
			check(await act_take(&"shrimp",Item.SHRIMP),"guest takes shrimp")
			check(await auto_target(&"prep"),"guest prep")
			await action(room.state.rules.chop_time+.4)
			await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_SHRIMP),"guest cut shrimp")
			check(await act_take(&"plates",Item.SHRIMP_PLATE),"guest plates shrimp")
			check(await act_take(&"hatch",Item.EMPTY),"guest serves shrimp")
			game._refresh_hud();check(panel.get_node("Text").text.contains(tr("Collect dirty plates at the return")),"guest sees actual collection tip")
			check(await act_take(&"returns",Item.DIRTY_PLATES),"guest collects plate")
			game._refresh_hud();check(panel.get_node("Text").text.contains(tr("Bring dirty plates to the sink")),"guest sees carry tip")
			check(await act_take(&"sink",Item.EMPTY),"guest loads sink")
			await action(room.state.rules.wash_time+.4)
		check(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.drained_plates==1,45000),"both see actual washed plate")
		print("PLATE LESSON LAN ",args[0]," served=",room.state.served," washed=",room.state.plates_washed," drained=",room.state.drained_plates," elapsed=",room.state.elapsed," failures=",failures)
		await return_lan_map(level_id,.7)
		await close_lan_game(.9)
		return
	check(panel.visible and panel.get_node("Text").text==tr("Fill an empty rice pot" if sushi else "Slice fish first"),"actual shared first-order coach visible")
	if not host:
		if sushi:
			check(await act_take(&"rice",Item.RICE),"guest real rice stock")
			game._refresh_hud()
			check(panel.get_node("Text").text==tr("Cook rice"),"legal raw rice guidance")
			check(await auto_target(&"stove"),"guest reaches rice cooker")
			await action()
			check(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_RAW),"actual rice cooking")
		check(await act_take(&"fish",Item.FISH),"guest real fish stock")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Put the ingredient on the prep board and keep holding Use."),"guest coach follows real local hand")
		check(await auto_target(&"prep"),"guest walks to actual current chopping board")
		await action(room.state.rules.chop_time+.4)
		check(await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_FISH),"actual guest cut fish")
		await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_FISH),"guest picks real cut fish")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Plate sliced fish"),"guest coach follows actual cut fish")
		check(await act_take(&"plates",Item.FISH_PLATE),"guest real finite plate")
		if sushi:
			check(await act_take(&"nori",Item.FISH_NORI),"actual legal nori combination")
			check(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_READY,15000),"actual rice cooked")
			check(await act_take(&"stove",Item.FISH_ROLL),"actual cooked rice combination")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"guest coach directs real serve")
		check(await auto_target(&"hatch"),"guest actual service counter")
		await action();check(await until_done(func():return room.state.served==1),"guest real sashimi service")
	check(await until_done(func():return room.state.served==1 and room.state.clean_plates==2,50000),"both see actual service and returned auto plate")
	var p:Vector3=room.cooks[2].position;var raw:Vector2=game.lan.players[1].pos
	check(absf(p.x)<8 and absf(p.z)<5 and Vector2(p.x,p.z).distance_to(raw)<.2,"old-range actual body and raw position agree")
	print("FIRST WORLD LAN ",args[0]," served=",room.state.served," clean=",room.state.clean_plates," elapsed=",room.state.elapsed," pos=",p," raw=",raw," failures=",failures)
	await return_lan_map(level_id, .7)
	await close_lan_game(.9)
