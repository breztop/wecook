extends "res://tests/world34_cloud_lan.gd"
const SERPENT_EDGE:=Vector2i(-7,4)
const SERPENT_HOST_PARK:=Vector2i(15,4)
const SERPENT_GUEST_PARK:=Vector2i(9,-6)
const SERPENT_END:=&"bench_21"
const SERPENT_IN:=&"bench_13"
const SERPENT_CHEESE:=&"bench_3"
const SERPENT_LETTUCE:=&"bench_4"

func serpent_lan_chop(id:StringName,raw:int,cut:int,board:StringName)->bool:
	if not await auto_take(id,raw) or not await auto_target(board):return false
	await action(room.state.rules.chop_time+.35)
	if not await until_done(func():return room.state.slots[board].item==cut):return false
	await action();return await until_done(func():return room.state.held_item(actor)==cut)

func serpent_lan_place(id:StringName,item:int)->bool:
	if not await auto_target(id):return false
	await action();return await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[id].item==item)

func serpent_lan_wash(number:int)->void:
	check(await auto_take(&"returns",Item.DIRTY_PLATES),"actual dirty plate")
	check(await auto_target(&"sink"),"actual shared sink");await action()
	check(await until_done(func():return room.state.in_sink==1),"actual dirty plate loaded")
	await action(room.state.rules.wash_time+.5)
	check(await until_done(func():return room.state.plates_washed==number and room.state.clean_plates==4),"actual four restored")

func host_flow()->void:
	check(await until_done(func():return room.cooks[2].position.distance_to(at(SERPENT_GUEST_PARK))<.36 and room.state.held_item(2)==Item.EMPTY and room.flight.food.parcels.is_empty(),60000),"actual guest hazard preflight and clear")
	print("SERPENT LAN HOST authoritative loss ",room.state.held_item(2)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	for i in 2:
		check(await until_done(func():return room.state.plates_washed==i and room.cooks[2].position.distance_to(at(SERPENT_GUEST_PARK))<.36,90000),"prior wash and guest clear")
		check(await auto_take(&"beef",Item.BEEF),"actual raw beef")
		check(await auto_target(SERPENT_IN),"actual original belt input");await action()
		check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.slots[SERPENT_IN].item==Item.BEEF or room.state.held_item(actor)==Item.EMPTY and room.state.slots[&"bench_14"].item==Item.BEEF),"actual one raw beef accepted by belt")
		print("SERPENT LAN HOST belt input ",i," at ",room.state.elapsed)
		check(await serpent_lan_chop(&"cheese",Item.CHEESE,Item.CUT_CHEESE,&"prep_2"),"actual cheese cut")
		check(await serpent_lan_place(SERPENT_CHEESE,Item.CUT_CHEESE),"actual cheese staged")
		if i==1:
			check(await serpent_lan_chop(&"lettuce",Item.LETTUCE,Item.CUT_LETTUCE,&"prep_2"),"actual lettuce cut")
			check(await serpent_lan_place(SERPENT_LETTUCE,Item.CUT_LETTUCE),"actual lettuce staged")
		check(await go(SERPENT_HOST_PARK),"host clears guest preparation and service route")

func guest_flow()->void:
	check(await auto_take(&"beef",Item.BEEF),"actual beef for water throw")
	check(await go(SERPENT_EDGE),"guest walks real western water edge")
	Input.action_press("move_left");await create_timer(.055).timeout;stop_input();await create_timer(.08).timeout
	Input.action_press("throw_food")
	check(await until_done(func():return room.flight.dots.has(actor) and room.flight.water_risk[actor]),"guest real Q red water warning")
	if room.flight.dots.has(actor):check(room.flight.dots[actor].get_child(9).material_override.albedo_color==Color("#ff6659"),"guest actual red ring")
	print("SERPENT LAN GUEST Q risk ",room.flight.water_risk[actor]," aim ",room.flight.aim_axes[actor]," pos ",room.cooks[actor].position)
	Input.action_release("throw_food")
	check(await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.flight.food.parcels.is_empty()),"actual host water loss replicated")
	print("SERPENT LAN GUEST replicated water loss ",room.state.held_item(actor)==Item.EMPTY," parcels ",room.flight.food.parcels.size())
	check(await go(SERPENT_GUEST_PARK),"guest clears initial route")
	for i in 2:
		check(await until_done(func():return room.state.slots[SERPENT_END].item==Item.BEEF and room.state.slots[SERPENT_CHEESE].item==Item.CUT_CHEESE and room.cooks[1].position.distance_to(at(SERPENT_HOST_PARK))<.36,90000),"actual all thirteen conveyor counters and toppings ready")
		if i==1:check(room.state.slots[SERPENT_LETTUCE].item==Item.CUT_LETTUCE,"original green burger topping ready")
		print("SERPENT LAN GUEST terminal ",i," at ",room.state.elapsed)
		check(await auto_take(SERPENT_END,Item.BEEF),"actual terminal raw beef acquired once")
		check(await auto_target(&"prep"),"actual prep");await action(room.state.rules.chop_time+.35)
		check(await until_done(func():return room.state.slots[&"prep"].item==Item.CUT_BEEF),"actual beef cut");await action()
		check(await until_done(func():return room.state.held_item(actor)==Item.CUT_BEEF),"actual cut beef acquired")
		check(await serpent_lan_place(&"pan",Item.PAN_BEEF),"actual shared pan loaded")
		check(await auto_take(&"plates",Item.PLATE),"actual finite plate")
		check(await until_done(func():return room.state.slots[&"pan"].item==Item.HOT_BEEF,16000),"actual cooked beef")
		check(await auto_take(&"pan",Item.BEEF_DISH),"actual plated beef")
		check(await auto_take(&"bun",Item.BURGER_DISH),"actual canonical burger")
		check(await auto_take(SERPENT_CHEESE,Item.CHEESEBURGER_DISH),"actual shared cheese combined")
		var dish:=Item.CHEESEBURGER_DISH
		if i==1:
			dish=Item.GREEN_BURGER_DISH
			check(await auto_take(SERPENT_LETTUCE,dish),"actual shared lettuce combined")
		check(await until_done(func():return room.state.matching_order(dish)>=0,50000),"actual released order")
		check(await auto_target(&"hatch"),"actual shared hatch");await action()
		check(await until_done(func():return room.state.served==i+1),"actual burger served")
		await serpent_lan_wash(i+1)
		print("SERPENT LAN GUEST meal ",i+1," washed ",room.state.plates_washed," at ",room.state.elapsed)
		check(await go(SERPENT_GUEST_PARK),"guest clears next path")

func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host"
	if not await start_lan_level(34):return
	build_safe();check(game._level_index==34 and room.networked,"formal display38")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return is_instance_valid(room) and room.state.served==2 and room.state.plates_washed==2 and room.state.clean_plates==4,150000),"both real meals and washes")
	if host:
		check(await until_done(func():return room.cooks[2].position.distance_to(at(SERPENT_GUEST_PARK))<.36,16000),"guest actual terminal position")
		await create_timer(.9).timeout
	print("SERPENT LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed," failures ",failures)
	await return_lan_map(34)
	await close_lan_game(0.0, 1, .25)
