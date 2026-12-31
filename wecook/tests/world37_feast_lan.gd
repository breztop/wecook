extends "res://tests/world34_cloud_lan.gd"
const FEAST_WEST:=Vector2i(-15,8)
const FEAST_EAST:=Vector2i(15,3)
const FEAST_TRAY:=&"bench_8"
const FEAST_OVEN:=&"oven"

func feast_chop(id:StringName,raw:int,cut:int,board:StringName)->bool:
	if not await auto_take(id,raw) or not await auto_target(board):return false
	await action(room.state.rules.chop_time+.35)
	if not await until_done(func():return room.state.slots[board].item==cut):return false
	await action();return await until_done(func():return room.state.held_item(actor)==cut)

func feast_place(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action();return await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[id].item==item)

func feast_topping(id:StringName,raw:int,cut:int,board:StringName)->bool:
	if not await feast_chop(id,raw,cut,board) or not await auto_target(FEAST_TRAY):return false
	await action();return await until_done(func():return room.state.held_item(actor)==Item.EMPTY)

func feast_wash(number:int)->void:
	check(await auto_take(&"returns",Item.DIRTY_PLATES),"actual dirty plate")
	check(await auto_target(&"sink"),"actual shared sink");await action()
	check(await until_done(func():return room.state.in_sink==1),"actual dirty plate loaded")
	await action(room.state.rules.wash_time+.5)
	check(await until_done(func():return room.state.plates_washed==number and room.state.clean_plates==4),"actual four plates conserved")

func host_flow()->void:
	check(await until_done(func():return room.cooks[2].position.distance_to(at(FEAST_EAST))<.36 and room.state.held_item(2)==Item.EMPTY and room.flight.food.parcels.is_empty(),50000),"guest preflight and authoritative loss")
	print("FEAST LAN HOST authoritative guest empty ",room.state.held_item(2)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	check(await feast_chop(&"beef",Item.BEEF,Item.CUT_BEEF,&"prep"),"actual beef cut")
	check(await feast_place(&"pan",Item.PAN_BEEF),"actual pan loaded")
	check(await go(FEAST_WEST),"host clears pan and bun route")
	print("FEAST LAN HOST real burger pan at ",room.state.elapsed)
	check(await until_done(func():return room.state.plates_washed==1 and room.cooks[2].position.distance_to(at(FEAST_EAST))<.36,65000),"first real wash and guest clear")
	check(await feast_topping(&"dough",Item.DOUGH,Item.CUT_DOUGH,&"prep_2"),"actual pizza dough")
	check(await feast_topping(&"tomato",Item.TOMATO,Item.CUT_TOMATO,&"prep"),"actual pizza tomato")
	check(await feast_topping(&"cheese",Item.CHEESE,Item.CUT_CHEESE,&"prep_2"),"actual pizza cheese")
	check(await auto_take(FEAST_TRAY,Item.BASE_7),"actual assembled raw pizza tray")
	check(await auto_target(FEAST_OVEN),"actual original pizza oven")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[FEAST_OVEN].item!=Item.EMPTY),"raw pizza loaded")
	check(await go(FEAST_WEST),"host clears oven route")
	print("FEAST LAN HOST real pizza oven at ",room.state.elapsed)

func guest_flow()->void:
	check(await auto_take(&"beef",Item.BEEF),"actual beef for open air hazard")
	check(await go(FEAST_WEST),"guest walks real southwest wing")
	Input.action_press("move_left");await create_timer(.06).timeout;stop_input();await create_timer(.08).timeout
	Input.action_press("throw_food")
	check(await until_done(func():return room.flight.dots.has(actor) and room.flight.water_risk[actor]),"guest real Q red cloud warning")
	if room.flight.dots.has(actor):check(room.flight.dots[actor].get_child(9).material_override.albedo_color==Color("#ff6659"),"guest red risk ring")
	print("FEAST LAN GUEST Q risk ",room.flight.water_risk[actor]," aim ",room.flight.aim_axes[actor]," pos ",room.cooks[actor].position)
	Input.action_release("throw_food")
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.flight.food.parcels.is_empty()),"host-authoritative drop replicated")
	print("FEAST LAN GUEST replicated drop ",room.state.held_item(actor)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	check(await go(FEAST_EAST),"guest clears prep route")
	check(await until_done(func():return room.state.slots[&"pan"].item in [Item.PAN_BEEF,Item.HOT_BEEF] and room.cooks[1].position.distance_to(at(FEAST_WEST))<.36,65000),"real pan handoff")
	check(await auto_take(&"plates",Item.PLATE),"finite burger plate")
	check(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_BEEF,15000),"actual cooked beef")
	check(await auto_take(&"pan",Item.BEEF_DISH),"actual meat on plate")
	check(await auto_take(&"bun",Item.BURGER_DISH),"actual canonical burger")
	check(await auto_target(&"hatch"),"actual hatch");await action()
	check(await until_done(func():return room.state.served==1),"actual burger service")
	await feast_wash(1)
	print("FEAST LAN GUEST burger washed at ",room.state.elapsed)
	check(await go(FEAST_EAST),"guest clears pizza prep route")
	check(await until_done(func():return room.state.slots[FEAST_OVEN].item!=Item.EMPTY and room.cooks[1].position.distance_to(at(FEAST_WEST))<.36,90000),"actual oven handoff")
	check(await auto_take(&"plates",Item.PLATE),"finite pizza plate")
	check(await until_done(func():return room.state.slots[FEAST_OVEN].item==Item.HOT_PIZZA,20000),"actual baked pizza")
	check(await auto_take(FEAST_OVEN,Item.PIZZA_DISH),"actual plated pizza")
	check(await until_done(func():return room.state.matching_order(Item.PIZZA_DISH)>=0,60000),"actual released pizza order")
	check(await auto_target(&"hatch"),"actual pizza service hatch");await action()
	check(await until_done(func():return room.state.served==2),"actual pizza served")
	check(await auto_take(FEAST_OVEN,Item.TRAY_0),"actual empty tray recovered")
	check(await feast_place(FEAST_TRAY,Item.TRAY_0),"actual reusable tray returned")
	await feast_wash(2)
	print("FEAST LAN GUEST pizza washed at ",room.state.elapsed)
	check(await go(FEAST_EAST),"guest real terminal position")

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(33):return
	build_safe();check(game._level_index==33 and room.networked,"formal display37")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.plates_washed==2 and room.state.clean_plates==4 and room.state.slots[FEAST_TRAY].item==Item.TRAY_0,150000),"both real burger and pizza, tray and plates")
	if host:
		check(await until_done(func():return room.cooks[2].position.distance_to(at(FEAST_EAST))<.36,16000),"guest actual terminal location")
		await create_timer(.9).timeout
	print("FEAST LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," tray ",room.state.slots[FEAST_TRAY].item," elapsed ",room.state.elapsed," failures ",failures)
	await return_lan_map(33)
	await close_lan_game(0.0, 1, .25)
