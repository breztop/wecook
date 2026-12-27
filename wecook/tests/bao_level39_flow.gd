extends "res://tests/bao_flow_base.gd"

func green_delivery(actor:int,proof:StringName,steam:StringName)->bool:
	if not await use(actor,proof):return false
	if not await use(actor,&"roll",S.BAO_ROLL_TIME):return false
	if not await use(actor,&"roll"):return false
	if not await use(actor,&"form"):return false
	if not await walk(actor,Vector3(-.65,0,-.65)):return false
	var other:=3-actor
	for ingredient in [&"bok",&"mush"]:
		if not await use(other,ingredient):return false
		if not await use(other,&"prep2",room.state.rules.chop_time):return false
		if not await use(other,&"prep2"):return false
		if not await use(other,&"mixfill"):return false
	if not await use(other,&"mixfill",room.state.rules.mix_time):return false
	if not await use(other,&"mixfill"):return false
	check(room.state.held_item(other)==I.GREEN_FILL,"green filling made from both cut ingredients")
	if not await use(other,&"form"):return false
	if not await walk(other,Vector3(6.7,0,0)):return false
	if not await use(actor,&"form",S.BAO_FORM_TIME):return false
	if not await use(actor,&"form"):return false
	check(room.state.held_item(actor)==I.RAW_GREEN_BAO,"green bun formed")
	if not await use(actor,steam):return false
	room.advance_work(room.state.rules.steam_time+.02,{})
	if not await use(actor,&"plates"):return false
	if not await use(actor,steam):return false
	check(room.state.held_item(actor)==I.GREEN_BAO_DISH,"green bun plated")
	if room.state.matching_order(I.GREEN_BAO_DISH)<0:room.advance_work(26.0,{})
	return await use(actor,&"hatch")
func _run():
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	await process_frame
	game._select_level(38);game._start_shift(true)
	room=game.kitchen;room.set_physics_process(false)
	await physics_frame
	check(room.scene_file_path=="res://levels/level_39/kitchen.tscn","real catalog selection")
	check(room.state.rules.duration==240 and room.level_rules.recipes.size()==2 and room.co_op,"240s and two dishes")
	check(room.state.rules.validation_error().is_empty(),"rules")
	check(room.stations[&"proof1"].kind==S.Kind.BAO_PROOF and room.stations[&"proof2"].kind==S.Kind.BAO_PROOF,"two explicit proof slots")
	var a:=await prep(1,&"proof1")
	if a:a=await pork_delivery(1,&"proof1",&"steam")
	var b:=await prep(2,&"proof2")
	if b:b=await walk(2,Vector3(-6.65,0,0))
	if b:b=await green_delivery(1,&"proof2",&"steam_2")
	check(a and b and room.state.served==2,"2 players actual cross-handoff deliveries")
	check(V.misses==0,"no cache miss during gameplay")
	print("BAO39_GAME seconds=",room.state.elapsed," served=",room.state.served," moves=",moves," cache=",V.FOOD.size())
	check(room.motion.decks.size()==3,"real U-shaped connected deck")
	print("BAO39_FLOW ",checks," checks ",fails," failures")
	game.queue_free();await process_frame;quit(int(fails>0))
