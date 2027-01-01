extends "res://tests/world28_reef_lan.gd"
## Real first-world movement; do not inject old hardcoded station positions
## or begin in online lobby during a LAN test.
func build_safe()->void:
	safe.clear()
	var q:=PhysicsShapeQueryParameters3D.new()
	var cap:=CapsuleShape3D.new();cap.radius=.29;cap.height=1.13
	q.shape=cap;q.collision_mask=1
	for x in range(-floori(room.bounds.x/.59),floori(room.bounds.x/.59)+1):
		for z in range(-floori(room.bounds.y/.59),floori(room.bounds.y/.59)+1):
			var p:=at(Vector2i(x,z))
			if absf(p.x)>room.bounds.x-.3 or absf(p.z)>room.bounds.y-.3:continue
			if p.distance_to(room.cooks[3-actor].position)<.72:continue
			if "--lantern" in OS.get_cmdline_user_args() and room.motion.support(p)==null:continue
			q.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.59,p.z))
			if not room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
			safe[Vector2i(x,z)]=true

func auto_target(id:StringName)->bool:
	build_safe()
	var st:Game.Kitchen.Station=room.stations[id]
	var cells:Array=[]
	for cell in safe:
		if "--lantern" in OS.get_cmdline_user_args() and room.motion.flow(at(cell))!=Vector3.ZERO:continue
		if st.horizontal_offset(at(cell)).length()<=room.REACH-.03:cells.append(cell)
	cells.sort_custom(func(a,b):return at(a).distance_to(room.cooks[actor].position)<at(b).distance_to(room.cooks[actor].position))
	for cell in cells:
		if await target(id,cell):return true
	print("FIRST TARGET FAIL ",id," at ",room.cooks[actor].position);return false

func act_take(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==item)

# Keep the actual moving deck frame for crossing and interaction, rather
# than targeting a stale fixed world coordinate as the basket drifts.
func balloon_cross(from:Node3D,to:Node3D,north:=false)->bool:
	var port=room.motion.decks[0]
	var from_edge:=Vector3(4.72,.025,1.18) if from==port else Vector3(-2.36,.025,1.18)
	var to_edge:=Vector3(4.72,.025,1.18) if to==port else Vector3(-2.36,.025,1.18)
	if north:from_edge.z=-1.18;to_edge.z=-1.18
	if not await move_rel(from,from_edge):return false
	if not await until_done(func():return absf(from.position.z-to.position.z)<.06,15000):return false
	return await move_rel(to,to_edge,3000) and room.motion.support(room.cooks[actor].position)==to and not room.fallen(actor)

func balloon_take(deck:Node3D,id:StringName,local:Vector3,item:int)->bool:
	if not await focus(deck,id,local):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==item)

func balloon_flow()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=actor==1
	var port:Node3D=room.motion.decks[0]
	var starboard:Node3D=room.motion.decks[1]
	var panel:=game.hud.get_node("Layout/LessonCoach")
	check(room.state.rules.duration==222 and room.state.rules.plate_stock==2 and panel.visible,"actual dual recipe HUD and rules")
	var outer_stock:bool=room.stations[&"tomato"].position.x>5.0
	if outer_stock:
		if host:
			check(await move_rel(port,Vector3(2.36,.025,-1.18)),"host approaches north handoff")
			check(await until_done(func():return room.state.slots[&"work_8"].item==Item.TOMATO and room.motion.support(room.cooks[2].position)==starboard,35000),"host sees guest tomato and clear lane")
			check(await balloon_take(port,&"work_8",Vector3(3.54,.025,-1.18),Item.TOMATO),"host picks tomato")
			check(await focus(port,&"prep_3",Vector3(-1.18,.025,-1.18)),"host reaches board")
			await action(room.state.rules.chop_time+.4)
			await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_TOMATO),"host chopped tomato")
			check(await until_done(func():return room.state.held_item(2)==Item.PASTA_DISH,55000),"host waits for guest plated pasta")
			check(await balloon_take(port,&"pan",Vector3(0,.025,-2.36),Item.EMPTY),"host loads sauce")
			check(await until_done(func():return room.state.slots[&"work_8"].item==Item.PASTA_DISH and room.motion.support(room.cooks[2].position)==starboard,35000),"host sees pasta handoff and clear lane")
			check(await move_rel(port,Vector3(3.54,.025,-1.18)),"host reaches handoff lane")
			check(await balloon_take(port,&"work_8",Vector3(3.54,.025,-1.18),Item.PASTA_DISH),"host picks plated pasta")
			check(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_TOMATO,15000),"host cooked sauce ready")
			check(await balloon_take(port,&"pan",Vector3(0,.025,-2.36),Item.TOMATO_PASTA_DISH),"host combines pasta")
			game._refresh_hud();check(panel.visible and panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"host guidance follows actual dish")
			check(await move_rel(port,Vector3(3.54,.025,-1.18)),"host reaches north lane")
			check(await balloon_cross(port,starboard,true),"host carries meal across north dock")
			check(await balloon_take(starboard,&"hatch",Vector3(-1.18,.025,1.18),Item.EMPTY),"host serves meal")
		else:
			check(await balloon_take(starboard,&"tomato",Vector3(1.18,.025,-1.18),Item.TOMATO),"guest outer tomato")
			check(await balloon_cross(starboard,port,true),"guest tomato crosses north dock")
			check(await balloon_take(port,&"work_8",Vector3(3.54,.025,-1.18),Item.EMPTY),"guest stages tomato")
			check(await balloon_cross(port,starboard,true),"guest returns north dock")
			check(await balloon_take(starboard,&"pasta",Vector3(1.18,.025,1.18),Item.PASTA),"guest outer pasta")
			check(await balloon_cross(starboard,port),"guest pasta crosses south dock")
			check(await balloon_take(port,&"stove_2",Vector3(2.36,.025,2.36),Item.EMPTY),"guest loads pasta")
			check(await balloon_take(port,&"plates_2",Vector3(4.72,.025,1.18),Item.PLATE),"guest takes clean plate")
			check(await until_done(func():return room.state.slots[&"stove_2"].item==Item.PASTA_READY,15000),"guest boiled pasta")
			check(await balloon_take(port,&"stove_2",Vector3(2.36,.025,2.36),Item.PASTA_DISH),"guest plates pasta")
			check(await balloon_cross(port,starboard),"guest plated pasta crosses south dock")
			check(await balloon_cross(starboard,port,true),"guest plated pasta crosses north dock")
			check(await balloon_take(port,&"work_8",Vector3(3.54,.025,-1.18),Item.EMPTY),"guest hands off pasta")
			check(await balloon_cross(port,starboard,true),"guest returns to starboard")
			check(await move_rel(starboard,Vector3(1.18,.025,0)),"guest clears starboard lane")
	elif host:
		check(await move_rel(port,Vector3(2.36,.025,-1.18)),"host approaches north handoff")
		check(await until_done(func():return room.state.slots[&"work_7"].item==Item.TOMATO,30000),"host sees guest tomato delivery")
		check(await balloon_take(port,&"work_7",Vector3(2.36,.025,-1.18),Item.TOMATO),"host picks tomato")
		check(await focus(port,&"prep_3",Vector3(-1.18,.025,-1.18)),"host reaches board")
		await action(room.state.rules.chop_time+.4)
		await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_TOMATO),"host chopped actual tomato")
		check(await until_done(func():return room.state.slots[&"stove_2"].item in [Item.PASTA_RAW,Item.PASTA_READY],35000),"host waits for pasta boil")
		check(await balloon_take(port,&"pan",Vector3(0,.025,-2.36),Item.EMPTY),"host loads sauce")
		check(await until_done(func():return room.state.slots[&"work_7"].item==Item.PASTA_DISH,30000),"host sees plated pasta")
		check(await move_rel(port,Vector3(2.36,.025,-1.18)),"host reaches handoff lane")
		check(await balloon_take(port,&"work_7",Vector3(2.36,.025,-1.18),Item.PASTA_DISH),"host collects plated pasta")
		check(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_TOMATO,15000),"host cooked sauce ready")
		check(await balloon_take(port,&"pan",Vector3(0,.025,-2.36),Item.TOMATO_PASTA_DISH),"host combines tomato pasta")
		game._refresh_hud();check(panel.visible and panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"host guidance follows actual dish")
		check(await move_rel(port,Vector3(3.54,.025,-1.18)) and await move_rel(port,Vector3(3.54,.025,1.18)),"host clears plate and table lane")
		check(await balloon_cross(port,starboard),"host actual crossing with meal")
		check(await balloon_take(starboard,&"hatch",Vector3(-1.18,.025,1.18),Item.EMPTY),"host serves meal")
	else:
		check(await balloon_take(starboard,&"tomato",Vector3(-2.36,.025,-1.18),Item.TOMATO),"guest takes tomato")
		check(await balloon_cross(starboard,port),"guest actual tomato crossing")
		check(await balloon_take(port,&"work_7",Vector3(2.36,.025,1.18),Item.EMPTY),"guest stages tomato")
		check(await balloon_cross(port,starboard),"guest actual return for pasta")
		check(await balloon_take(starboard,&"pasta",Vector3(-2.36,.025,1.18),Item.PASTA),"guest takes pasta")
		check(await balloon_cross(starboard,port),"guest actual pasta crossing")
		check(await balloon_take(port,&"stove_2",Vector3(2.36,.025,2.36),Item.EMPTY),"guest loads pasta")
		check(await balloon_take(port,&"plates_2",Vector3(4.72,.025,1.18),Item.PLATE),"guest takes clean plate")
		check(await until_done(func():return room.state.slots[&"stove_2"].item==Item.PASTA_READY,15000),"guest sees boiled pasta")
		check(await balloon_take(port,&"stove_2",Vector3(2.36,.025,2.36),Item.PASTA_DISH),"guest plates pasta")
		check(await balloon_take(port,&"work_7",Vector3(2.36,.025,1.18),Item.EMPTY),"guest hands off plate")
		check(await move_rel(port,Vector3(1.18,.025,2.36)),"guest clears port lane")
	check(await until_done(func():return room.state.served==1 and room.state.score>0,40000),"both see real pasta served and score")
	print("BALLOONS LAN ",args[0]," served=",room.state.served," score=",room.state.score," elapsed=",room.state.elapsed," failures=",failures)
	# Both independent peers verify the actual score before advancing only
	# the authority's clock for the otherwise unneeded remaining shift.
	var barrier:=args[args.size()-1]
	var f:=FileAccess.open(barrier.path_join(args[0]),FileAccess.WRITE)
	f.store_32(room.state.score);f.close()
	if host:
		check(await until_done(func():return FileAccess.file_exists(barrier.path_join("guest")),10000),"guest real score confirmation")
		var remote:=FileAccess.open(barrier.path_join("guest"),FileAccess.READ)
		check(remote!=null and remote.get_32()==room.state.score,"actual paired score before bell")
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	check(await until_done(func():return game.page is Game.ShiftResult,10000),"actual settled result on both peers")
	await return_lan_map(4,.7)
	await close_lan_game(.9)

# The original River Fry rafts never form a walking bridge in co-op.
# Aim and release actual Q input only during an aligned drift window.
func river_lip(deck:Node3D,send:bool)->bool:
	var sign_z:=signf(deck.position.z)
	if not await move_rel(deck,Vector3(0,.025,-sign_z*1.77)):return false
	if send:
		Input.action_press("move_forward" if sign_z>0 else "move_back")
		await create_timer(.055).timeout;stop_input()
	return room.motion.support(room.cooks[actor].position)==deck and not room.fallen(actor)

func river_send(deck:Node3D,other:Node3D,item:int)->bool:
	if not await river_lip(deck,true):return false
	if not await until_done(func():return absf(deck.position.x)<.06 and absf(other.position.x)<.06 and room.state.held_item(3-actor)==Item.EMPTY and absf(room.cooks[3-actor].position.x-other.position.x)<.36 and absf(room.cooks[3-actor].position.z-other.position.z)>1.45,22000):return false
	Input.action_press("throw_food");await create_timer(.14).timeout
	check(not room.flight.water_risk[actor],"actual aligned Q has no false water warning")
	Input.action_release("throw_food")
	var ok:=await until_done(func():return room.state.held_item(3-actor)==item,3500)
	print("RIVER Q ",actor," item=",item," caught=",ok," time=",room.state.elapsed," pos=",room.cooks[actor].position," other=",room.cooks[3-actor].position)
	return ok

func river_fry_flow()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=actor==1
	var north:Node3D=room.motion.decks[0]
	var south:Node3D=room.motion.decks[1]
	var panel:=game.hud.get_node("Layout/LessonCoach")
	var barrier:=args[args.size()-1]
	var fryer_side:bool=room.motion.support(room.cooks[actor].position)==south
	check(room.state.rules.duration==227 and not room.motion.decks[2].visible and room.motion.support(room.cooks[3-actor].position)==(north if fryer_side else south),"original LAN starting assignments and no duo bridge")
	game._refresh_hud();check(panel.visible and panel.get_node("Text").text==tr("Chop chicken or potato, then toss it into the fryer."),"shared river recipe guidance")
	if fryer_side:
		check(await balloon_take(south,&"potato",Vector3(2.36,.025,.59),Item.POTATO),"actual potato on south raft")
		check(await river_lip(south,true),"physically approach water lip")
		check(await until_done(func():return absf(south.position.x)>1.6 and fposmod(room.motion.clock,16.)<10.,15000),"actual rafts drift apart")
		Input.action_press("throw_food")
		check(await until_done(func():return room.flight.water_risk[actor],1800),"real Q predicts risky water landing")
		game._refresh_hud();check(game.hud.players[actor-1].get_node("InteractionHint").text.contains(tr("May land in water")),"real water warning HUD")
		Input.action_release("throw_food")
		check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.flight.food.parcels.is_empty(),3500),"actual lost raw throw finishes and does not create food")
		check(await balloon_take(south,&"potato",Vector3(2.36,.025,.59),Item.POTATO),"take replacement potato")
		check(await river_send(south,north,Item.POTATO),"actual raw potato catch across river")
		check(await river_lip(south,false),"host physically waits for return throw")
		check(await until_done(func():return room.state.held_item(actor)==Item.CUT_POTATO,35000),"host catches chopped potato")
		check(await balloon_take(south,&"fryer_2",Vector3(3.54,.025,.59),Item.EMPTY),"real load fryer")
		check(await balloon_take(south,&"plates",Vector3(1.18,.025,.59),Item.PLATE),"real clean plate")
		check(await until_done(func():return room.state.slots[&"fryer_2"].item==Item.HOT_POTATO,15000),"real fries cooked")
		check(await balloon_take(south,&"fryer_2",Vector3(3.54,.025,.59),Item.FRIES_DISH),"real finished fries")
		game._refresh_hud();check(panel.visible and panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"LAN local fryer player sees real serve instruction")
		check(await until_done(func():return FileAccess.file_exists(barrier.path_join("prep-observed")),10000),"guest verifies own independent guidance")
		check(await balloon_take(south,&"hatch",Vector3(-1.18,.025,.59),Item.EMPTY),"actual fries served")
	else:
		check(await river_lip(north,false),"guest waits on north lip")
		check(await until_done(func():return room.state.held_item(actor)==Item.POTATO,55000),"guest real raw potato catch")
		check(await focus(north,&"prep",Vector3(-2.36,.025,-.59)),"guest physical cutting board")
		await action(room.state.rules.chop_time+.35)
		await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_POTATO),"guest real potato chopping")
		check(await river_send(north,south,Item.CUT_POTATO),"guest actual chopped return throw")
		check(await until_done(func():return room.state.held_item(3-actor)==Item.FRIES_DISH,28000),"guest sees shared matching fries")
		game._refresh_hud();check(panel.visible and panel.get_node("Text").text==tr("Chop chicken or potato, then toss it into the fryer."),"LAN chop player guidance stays local despite other cook holding meal")
		FileAccess.open(barrier.path_join("prep-observed"),FileAccess.WRITE).close()
	check(await until_done(func():return room.state.served==1 and room.state.score>0,22000),"both actual service and score")
	print("RIVER FRY LAN ",args[0]," served=",room.state.served," score=",room.state.score," elapsed=",room.state.elapsed," failures=",failures)
	if failures>0:quit(1);return
	var f:=FileAccess.open(barrier.path_join(args[0]),FileAccess.WRITE);f.store_32(room.state.score);f.close()
	if host:
		check(await until_done(func():return FileAccess.file_exists(barrier.path_join("guest")),10000),"guest confirms actual score")
		var remote:=FileAccess.open(barrier.path_join("guest"),FileAccess.READ)
		if remote==null or remote.get_32()!=room.state.score:check(false,"actual paired score mismatch");quit(1);return
		room.advance_work(room.state.rules.duration-room.state.elapsed,{})
		room.refresh_world()
	check(await until_done(func():return game.page is Game.ShiftResult,10000),"true result after both scores confirmed")
	await return_lan_map(6,.9)
	await close_lan_game(.9)

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	var river_fry:bool="--river-fry" in args
	var balloons:bool="--balloons" in args
	var tea:bool="--tea" in args
	var lantern:bool="--lantern" in args
	var sushi:bool="--sushi" in args or tea or lantern
	var plate_lesson:bool="--plate-lesson" in args
	var pasta_lesson:bool="--pasta-lesson" in args
	var fryer_lesson:bool="--fryer-lesson" in args
	var level_id:=6 if river_fry else (46 if fryer_lesson else (4 if balloons else (45 if pasta_lesson else (44 if plate_lesson else (3 if lantern else (2 if tea else (1 if sushi else 0)))))))
	if not await start_lan_level(level_id):return
	if river_fry:
		await river_fry_flow()
		return
	if balloons:
		await balloon_flow()
		return
	motion=room.get_node("World");build_safe()
	check(game._level_index==level_id and room.networked and room.state.rules.auto_plates!= (plate_lesson or tea or lantern),"actual normal or teaching kitchen")
	var panel:=game.hud.get_node("Layout/LessonCoach")
	game._refresh_hud()
	if fryer_lesson:
		check(room.state.rules.duration==50 and panel.visible and panel.get_node("Text").text.begins_with("1/2"),"actual 50s fryer tutorial")
		for count in 2:
			if host:
				check(await act_take(&"potato",Item.POTATO),"host real potato")
				check(await auto_target(&"prep"),"host reaches actual board")
				await action(room.state.rules.chop_time+.4)
				await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_POTATO),"host actual chopped potato")
				check(await act_take(&"handoff",Item.EMPTY),"host stages chopped potato")
				check(await move_rel(motion,Vector3(-2.36,.025,.59)),"host clears shared pass")
			else:
				check(await until_done(func():return room.state.slots[&"handoff"].item==Item.CUT_POTATO,18000),"guest sees staged potato")
				check(await act_take(&"handoff",Item.CUT_POTATO),"guest receives chopped potato")
				check(await act_take(&"fryer",Item.EMPTY),"guest loads fryer")
				check(await act_take(&"plates",Item.PLATE),"guest holds plate while frying")
				check(await until_done(func():return room.state.slots[&"fryer"].item==Item.HOT_POTATO,12000),"guest cooked fries ready")
				game._refresh_hud();check(panel.visible and panel.get_node("Text").text.contains(tr("Collect fries with a plate")),"actual ready-fryer guidance")
				check(await act_take(&"fryer",Item.FRIES_DISH),"guest plates fries")
				check(await until_done(func():return room.state.matching_order(Item.FRIES_DISH)>=0,13000),"actual second ticket timing")
				check(await act_take(&"hatch",Item.EMPTY),"guest serves fries")
			check(await until_done(func():return room.state.served==count+1,22000),"both see genuine served ticket")
		check(room.state.elapsed<50 and room.state.score>=175 and room.state.stars()==3,"both see completed 50s lesson with three stars")
		print("FRYER LESSON LAN ",args[0]," served=",room.state.served," score=",room.state.score," elapsed=",room.state.elapsed," failures=",failures)
		# Complete through the actual lesson result, without accelerating time.
		check(await until_done(func():return game.page is Game.ShiftResult,43000),"real tutorial result without clock acceleration")
		check(room.state.served==2 and room.state.score>=175 and room.state.stars()==3,"completed result preserves score and stars")
		await return_lan_map(level_id,.9)
		await close_lan_game(.9)
		return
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
	if pasta_lesson:
		check(room.state.rules.duration==50 and panel.visible and panel.get_node("Text").text.begins_with("1/2"),"actual 50s pasta lesson HUD")
		if host:
			check(await act_take(&"tomato",Item.TOMATO),"host actual tomato")
			check(await auto_target(&"prep"),"host reaches board")
			await action(room.state.rules.chop_time+.35)
			await action();check(await until_done(func():return room.state.held_item(actor)==Item.CUT_TOMATO),"host chopped tomato")
			check(await until_done(func():return room.state.slots[&"stove"].item in [Item.PASTA_RAW,Item.PASTA_READY]),"host observes guest boiling")
			check(await act_take(&"pan",Item.EMPTY),"host loads sauce pan")
			check(await until_done(func():return room.state.slots[&"pan"].item==Item.PAN_TOMATO),"host actual sauce heating")
			game._refresh_hud();check(panel.get_node("Text").text.contains(tr("Watch both pots · take a plate")),"host updated frying guidance")
			check(await until_done(func():return room.state.slots[&"handoff"].item==Item.PASTA_DISH,18000),"host sees actual guest pasta handoff")
			check(await act_take(&"handoff",Item.PASTA_DISH),"host collects actual pasta plate")
			check(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_TOMATO),"host sees cooked sauce")
			check(await act_take(&"pan",Item.TOMATO_PASTA_DISH),"host adds cooked sauce")
			check(await act_take(&"hatch",Item.EMPTY),"host serves pasta")
		else:
			check(await act_take(&"pasta",Item.PASTA),"guest actual pasta")
			check(await act_take(&"stove",Item.EMPTY),"guest loads pot")
			check(await until_done(func():return room.state.slots[&"pan"].item==Item.PAN_TOMATO,15000),"guest actual sauce heating")
			game._refresh_hud();check(panel.get_node("Text").text.contains(tr("Watch both pots · take a plate")),"guest updated frying guidance")
			check(await act_take(&"plates",Item.PLATE),"guest takes plate")
			check(await until_done(func():return room.state.slots[&"stove"].item==Item.PASTA_READY,15000),"guest sees boiled pasta")
			check(await act_take(&"stove",Item.PASTA_DISH),"guest plates pasta")
			check(await act_take(&"handoff",Item.EMPTY),"guest hands off pasta")
		check(await until_done(func():return room.state.served==1,45000),"both see real pasta served")
		print("PASTA LESSON LAN ",args[0]," served=",room.state.served," elapsed=",room.state.elapsed," failures=",failures)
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
		check(await act_take(&"cucumber" if tea else &"fish",Item.CUCUMBER if tea else Item.FISH),"guest real recipe ingredient")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Put the ingredient on the prep board and keep holding Use."),"guest coach follows real local hand")
		check(await auto_target(&"prep_2" if tea else &"prep"),"guest walks to actual current chopping board")
		await action(room.state.rules.chop_time+.4)
		check(await until_done(func():return room.state.slots[&"prep_2" if tea else &"prep"].item==(Item.CUT_CUCUMBER if tea else Item.CUT_FISH)),"actual guest chopped filling")
		await action();check(await until_done(func():return room.state.held_item(actor)==(Item.CUT_CUCUMBER if tea else Item.CUT_FISH)),"guest picks real chopped filling")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Plate" if tea else "Plate sliced fish"),"guest coach follows actual chopped filling")
		check(await act_take(&"plates",Item.CUCUMBER_PLATE if tea else Item.FISH_PLATE),"guest real finite plate")
		if sushi:
			check(await act_take(&"nori",Item.CUCUMBER_NORI if tea else Item.FISH_NORI),"actual legal nori combination")
			check(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_READY,15000),"actual rice cooked")
			check(await act_take(&"stove",Item.CUCUMBER_ROLL if tea else Item.FISH_ROLL),"actual cooked rice combination")
		game._refresh_hud()
		check(panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"guest coach directs real serve")
		check(await auto_target(&"hatch"),"guest actual service counter")
		await action();check(await until_done(func():return room.state.served==1),"guest real meal service")
	check(await until_done(func():return room.state.served==1 and room.state.clean_plates==(3 if lantern else 2),50000),"both see actual served meal and expected plate inventory")
	var p:Vector3=room.cooks[2].position;var raw:Vector2=game.lan.players[1].pos
	check(absf(p.x)<room.bounds.x and absf(p.z)<room.bounds.y and Vector2(p.x,p.z).distance_to(raw)<.2,"old-range actual body and raw position agree")
	print("EARLY MAIN WORLD LAN ",args[0]," served=",room.state.served," clean=",room.state.clean_plates," elapsed=",room.state.elapsed," pos=",p," raw=",raw," failures=",failures)
	await return_lan_map(level_id, .7)
	await close_lan_game(.9)
