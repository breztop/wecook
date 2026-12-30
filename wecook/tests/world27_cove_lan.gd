extends "res://tests/world20_lan_flow.gd"
const State:=Game.Kitchen.State
const DISH:=[Item.FISH_PLATE,Item.STEAMED_FISH_DISH,Item.STEAMED_CRAB_DISH,Item.GARLIC_SCALLOPS_DISH]
const RAW:=[Item.CUT_FISH,Item.CUT_FISH,Item.CUT_CRAB]
func walk(x:float,z:float)->bool:
	return await move_rel(motion,Vector3(x,.001,z),6500)
func target(id:StringName,x:float,z:float)->bool:
	return await focus(motion,id,Vector3(x,.001,z))
func north_right()->bool:
	var held:=room.state.held_item(actor)
	return await walk(5.31,1.18) and await walk(5.31,-2.36) and not room.fallen(actor) and room.state.held_item(actor)==held
func east_pier()->bool:
	var held:=room.state.held_item(actor)
	var at:Vector3=room.cooks[actor].position
	# Already on the right pier: do not diagonally backtrack through
	# the authentic water corner north of the dock.
	if at.x>3.54 and at.z> -1.15:
		return await walk(5.31,at.z) and not room.fallen(actor) and room.state.held_item(actor)==held
	return await walk(5.31,-2.36) and await walk(5.31,-.59) and not room.fallen(actor) and room.state.held_item(actor)==held
func cove_stock(recipe:int)->bool:
	var crab:=recipe==2
	var z:float=3.54 if crab else 0.0
	if not await walk(-5.31,-2.36) or not await target(&"catchcrab" if crab else &"catchfish",-5.31,z):return false
	await action()
	var dirty:=Item.DIRTY_CRAB if crab else Item.DIRTY_FISH
	if not await until_done(func():return room.state.held_item(actor)==dirty):return false
	if not await walk(-5.31,-2.36) or not await target(&"rinse",-4.13,-2.95):return false
	await action()
	if not await until_done(func():return room.state.slots[&"rinse"].item==dirty):return false
	await action(State.RINSE_TIME+.2)
	var clean:=Item.CRAB if crab else Item.FISH
	if not await until_done(func():return room.state.slots[&"rinse"].item==clean):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==clean):return false
	var board:=&"prep2" if crab else &"prep";var x:float=-1.77 if crab else -2.95
	if not await walk(-4.13,-2.36) or not await target(board,x,-2.95):return false
	await action(room.state.rules.chop_time+.25)
	if not await until_done(func():return room.state.slots[board].item==RAW[recipe]):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==RAW[recipe])
func host_flow()->void:
	for recipe in 3:
		check(await cove_stock(recipe),"P1 actual catch rinse cut %d"%recipe)
		check(await until_done(func():return room.state.served>=recipe and room.state.slots[&"bench1"].item==Item.EMPTY,23000),"prior handoff clear")
		check(await walk(-2.36,-2.36) and await target(&"bench1",-.59,-2.95),"P1 real central prep handoff")
		check(room.state.held_item(actor)==RAW[recipe] and not room.fallen(actor),"raw preserved over north aisle")
		await action(.16)
		check(await until_done(func():return room.state.slots[&"bench1"].item==RAW[recipe]),"actual shared counter handoff")
		check(await walk(-2.36,-2.36) and await walk(-5.31,-2.36),"P1 clears north aisle")
		print("COVE LAN staged ",recipe," elapsed ",room.state.elapsed)
func guest_handoff(recipe:int)->bool:
	if not await until_done(func():return room.state.slots[&"bench1"].item==RAW[recipe] and room.cooks[1].position.x<-2.36,35000):return false
	if not await north_right() or not await target(&"bench1",-.59,-2.95):return false
	await action(.16)
	return await until_done(func():return room.state.held_item(actor)==RAW[recipe])
func take_plate()->bool:
	if not await east_pier():return false
	if room.state.drained_plates>0:
		var s=room.stations[&"drain"]
		if not await walk(5.31,2.36) or not await target(&"drain",s.position.x,2.95):return false
	else:
		if not await target(&"platestock",6.49,-.59):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==Item.PLATE or room.state.held_item(actor)==Item.FISH_PLATE)
func serve_dish(recipe:int)->bool:
	if not await east_pier() or not await target(&"hatch",6.49,.59):return false
	var before:=room.state.served
	if room.state.held_item(actor)!=DISH[recipe]:return false
	await action()
	var ok:=await until_done(func():return room.state.held_item(actor)==Item.EMPTY and room.state.served==before+1)
	print("COVE LAN served ",recipe," elapsed ",room.state.elapsed," stock ",room.state.clean_plates," dirty ",room.state.awaiting_pickup)
	return ok
func wash_pair()->bool:
	if not await walk(5.31,1.18) or not await target(&"returns",4.13,2.95):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.DIRTY_PLATES and room.state.dirty_hands[actor]==2):return false
	if not await target(&"sink",6.49,2.95):return false
	await action()
	if not await until_done(func():return room.state.in_sink==2 and room.state.held_item(actor)==Item.EMPTY):return false
	await action(room.state.rules.wash_time*2+.3)
	return await until_done(func():return room.state.clean_plates==4 and room.state.in_sink==0)
func load_steam(raw:int)->bool:
	if not await target(&"steam",1.77,-2.95):return false
	await action()
	return await until_done(func():return room.state.slots[&"steam"].item==raw)
func plate_heat(id:StringName,ready:int,recipe:int,x:float)->bool:
	if not await take_plate():return false
	if not await until_done(func():return room.state.slots[id].item==ready,14000):return false
	if not await north_right() or not await target(id,x,-2.95):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==DISH[recipe])
func guest_flow()->void:
	check(await guest_handoff(0),"P2 actual sliced fish handoff")
	check(await take_plate() and room.state.held_item(actor)==Item.FISH_PLATE,"actual fish combined with real plate rack")
	check(await serve_dish(0),"real sashimi served")
	check(await guest_handoff(1),"real second fish handoff")
	check(await load_steam(Item.CUT_FISH),"actual fish steamer")
	check(await plate_heat(&"steam",Item.HOT_STEAMED_FISH,1,1.77),"actual plated steamed fish")
	check(await serve_dish(1),"real steamed fish served")
	check(await wash_pair(),"real pair of dirty plates washed and four stock restored")
	check(await guest_handoff(2),"actual prepared crab")
	check(await load_steam(Item.CUT_CRAB),"actual crab steamer")
	check(await target(&"scallop",4.13,-2.95),"actual new scallop stock")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.SCALLOP_RAW),"real scallop raw item")
	check(await target(&"grill",2.95,-2.95),"actual independent seafood grill")
	await action()
	check(await until_done(func():return room.state.slots[&"grill"].item==Item.SCALLOP_RAW),"actual simultaneous two heat stations")
	check(room.state.slots[&"steam"].item in [Item.CUT_CRAB,Item.HOT_STEAMED_CRAB],"real crab still heating or ready")
	check(await plate_heat(&"steam",Item.HOT_STEAMED_CRAB,2,1.77),"actual crab plate from shared finite rack")
	check(await serve_dish(2),"real crab served")
	check(await plate_heat(&"grill",Item.HOT_GARLIC_SCALLOPS,3,2.95),"real garlic scallop plate")
	check(await serve_dish(3),"real fourth new dish served")
	check(await wash_pair(),"actual final two dirty plates returned and washed")
	print("COVE LAN guest total washes ",room.state.plates_washed," elapsed ",room.state.elapsed)
func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=23;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	check(game.page.progress.stars.size()==47,"actual campaign sync")
	if host:game.page.park(Order.stop_for_id(23));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"real start");quit(1);return
	room=game.kitchen;motion=room.motion
	check(game._level_index==23 and room.networked and room.stations.size()==21 and not room.state.rules.auto_plates and room.state.rules.recipes.size()==4,"official new cove27 actual source")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==4 and room.state.clean_plates==4 and room.state.plates_washed==4,100000),"both real four dishes and four washes")
	print("COVE LAN ",args[0]," served ",room.state.served," stock ",room.state.clean_plates," washed ",room.state.plates_washed," elapsed ",room.state.elapsed)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(23),"actual returned to displayed27 flag")
	print("COVE LAN ",args[0],": ",failures," failures")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await process_frame;await create_timer(1.).timeout;quit(int(failures>0))
