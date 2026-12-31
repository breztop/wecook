extends "res://tests/world20_lan_flow.gd"
const State:=Game.Kitchen.State
const SHRIMP_CUT:=Item.CUT_SHRIMP
var real_throws:=0

func walk(x:float,z:float)->bool:
	return await move_rel(motion,Vector3(x,.001,z),5500)

func station(id:StringName,x:float,z:float)->bool:
	return await focus(motion,id,Vector3(x,.001,z))

func cross_right(to_right:bool)->bool:
	var dir:=1.0 if to_right else -1.0
	if not await walk(-dir*2.36,.59):return false
	var held:=room.state.held_item(actor)
	if not await walk(dir*2.36,.59):return false
	var ok:bool=not room.fallen(actor) and room.state.held_item(actor)==held
	print("SUSHI LAN bridge P",actor," to_right ",to_right," held ",held," elapsed ",room.state.elapsed," ok ",ok)
	return ok

func chop_live(source:StringName,x:float,dirty:int,clean:int,cut:int)->bool:
	if not await walk(-2.36,-1.18) or not await walk(x,-1.18) or not await station(source,x,-1.77):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==dirty):return false
	if not await walk(x,-1.18) or not await walk(-2.36,-1.18) or not await station(&"rinse",-2.36,-2.95):return false
	await action()
	if not await until_done(func():return room.state.slots[&"rinse"].item==dirty):return false
	await action(State.RINSE_TIME+.25)
	if not await until_done(func():return room.state.slots[&"rinse"].item==clean):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==clean):return false
	if not await walk(-2.36,-1.18) or not await walk(-3.54,.59) or not await station(&"prep",-3.54,1.77):return false
	await action(room.state.rules.chop_time+.25)
	if not await until_done(func():return room.state.slots[&"prep"].item==cut):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==cut)

func throw_from_bridge(cut:int)->bool:
	# The moved corner table is reachable from the outer left aisle.
	# Try legal real keyboard aiming positions, never inject a throw vector.
	for spot in [Vector2(-1.18,1.77),Vector2(-1.77,1.18),Vector2(-1.77,1.77)]:
		if not await walk(-2.36,1.18) or not await walk(spot.x,spot.y):continue
		stop_input();Input.action_press("move_right");Input.action_press("move_back")
		await create_timer(.075).timeout;stop_input()
		await create_timer(.055).timeout
		var facing:Vector3=room.cooks[actor].facing
		var path=room.flight.aim_path(actor,Vector2(facing.x,facing.z))
		if not path.valid or path.station!=&"assembly":
			print("THROW AIM retry ",room.cooks[actor].position," facing ",facing," actual target ",path.station," at ",path.target)
			continue
		Input.action_press("throw_food");await create_timer(.16).timeout;Input.action_release("throw_food")
		var ok:=await until_done(func():return room.state.slots[&"assembly"].item==cut or (room.state.held_item(actor)==Item.EMPTY and room.state.held_item(2) in [Item.FISH_PLATE,Item.SHRIMP_PLATE,cut]),5000)
		if ok:real_throws+=1
		print("SUSHI LAN actual thrown ",cut," to ",path.station," elapsed ",room.state.elapsed," ok ",ok)
		return ok
	return false

func actual_host_flow():
	check(await chop_live(&"fish",-6.49,Item.DIRTY_FISH,Item.FISH,Item.CUT_FISH),"real host first fish catch/rinse/cut")
	check(await cross_right(true),"host actual bridge to other pier with sliced fish")
	check(await station(&"assembly",1.18,2.95),"host genuine new assembly handoff table")
	await action();check(await until_done(func():return room.state.slots[&"assembly"].item==Item.CUT_FISH),"actual fish staged")
	check(await walk(2.36,.59) and await cross_right(false),"host actual return across bridge")
	check(await chop_live(&"shrimp",-4.13,Item.DIRTY_SHRIMP,Item.SHRIMP,Item.CUT_SHRIMP),"actual shrimp catch/rinse/cut")
	check(await until_done(func():return room.state.served>=1 and room.state.slots[&"assembly"].item==Item.EMPTY,18000),"first actual plate served before next throw")
	check(await throw_from_bridge(Item.CUT_SHRIMP),"actual diagonal raw shrimp handoff throw")
	check(await chop_live(&"fish",-6.49,Item.DIRTY_FISH,Item.FISH,Item.CUT_FISH),"actual third fish catch/rinse/cut")
	check(await until_done(func():return room.state.served>=2 and room.state.slots[&"assembly"].item==Item.EMPTY,18000),"second actual dish served before rice handoff")
	check(await throw_from_bridge(Item.CUT_FISH),"actual diagonal fish handoff throw for sushi")
	check(await walk(-3.54,.59),"host clears bridge")
	print("SUSHI LAN host real throws ",real_throws)

func collect_plate()->bool:
	if not await walk(5.90,.59) or not await station(&"plates",5.90,-1.77):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.PLATE):return false
	return await walk(3.54,.59)

func finish_plate(expected:int,cut:int,first:bool)->bool:
	if not await until_done(func():return room.state.slots[&"assembly"].item==cut,30000):return false
	if first and not await until_done(func():return room.cooks[1].position.x<-.59,7000):return false
	if not await station(&"assembly",1.18,2.95):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==expected)

func serve_now()->bool:
	if not await walk(4.72,.59) or not await walk(6.49,.59) or not await station(&"hatch",7.08,-1.77):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.clean_plates==3 and room.state.awaiting_pickup==0)

func actual_guest_flow():
	check(await collect_plate(),"guest real first finite plate")
	check(await finish_plate(Item.FISH_PLATE,Item.CUT_FISH,true),"guest actual fish sashimi assembled from physical handoff")
	check(await serve_now() and room.state.served==1,"guest first actual fish plate automatically returns")
	check(await collect_plate(),"guest second finite plate")
	check(await finish_plate(Item.SHRIMP_PLATE,Item.CUT_SHRIMP,false),"guest real thrown shrimp assembled")
	check(await serve_now() and room.state.served==2,"guest second shrimp actual plate returned")
	check(await walk(2.36,.59) and await station(&"rice",1.18,-1.77),"guest actual rice stock")
	await action();check(await until_done(func():return room.state.held_item(actor)==Item.RICE),"actual raw rice")
	check(await station(&"stove",2.36,-1.77),"actual rice pot")
	await action();check(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_RAW),"actual rice loaded")
	check(await collect_plate(),"guest third finite plate")
	check(await finish_plate(Item.FISH_PLATE,Item.CUT_FISH,false),"actual third fish plate")
	check(await walk(4.72,.59) and await station(&"nori",4.72,-1.77),"actual nori source")
	await action();check(await until_done(func():return room.state.held_item(actor)==Item.FISH_NORI),"actual nori combined")
	check(await until_done(func():return room.state.slots[&"stove"].item==Item.POT_READY,13000),"actual cooked rice ready")
	check(await station(&"stove",2.36,-1.77),"actual rice assembly")
	await action();check(await until_done(func():return room.state.held_item(actor)==Item.FISH_ROLL),"actual fish sushi completed")
	check(await serve_now() and room.state.served==3,"third dish served and plate automatically returned")
	print("SUSHI LAN guest served three at ",room.state.elapsed)

func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(21, 11000, true):return
	check(game._level_index==21 and room.networked and room.state.rules.duration==180 and room.stations.size()==20,"actual display25")
	check(room.follow_actor==actor and room.state.rules.auto_plates,"real independent view and original auto plates")
	if host:await actual_host_flow()
	else:await actual_guest_flow()
	check(await until_done(func():return room.state.served==3 and room.state.clean_plates==3,75000),"both peers actual three auto-return dishes")
	check(room.state.awaiting_pickup==0 and room.state.plates_washed==0,"original auto-return not manual sink")
	print("SUSHI LAN ",args[0]," served ",room.state.served," clean ",room.state.clean_plates," elapsed ",room.state.elapsed)
	await return_lan_map(21, 1.0)
	print("SUSHI LAN ",args[0],": ",failures," failures")
	await close_lan_game(.8, 2, 1.0)
