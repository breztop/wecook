extends "res://tests/bao_flow_base.gd"

func _run():
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	await process_frame
	game._select_level(37);game._start_shift(true)
	room=game.kitchen;room.set_physics_process(false)
	await physics_frame
	check(room.scene_file_path=="res://levels/level_38/kitchen.tscn","real catalog selection")
	check(room.state.rules.duration==210 and room.level_rules.recipes.size()==2 and room.co_op,"210s and two dishes")
	check(room.state.rules.validation_error().is_empty(),"rules")
	check(room.stations[&"proof1"].kind==S.Kind.BAO_PROOF and room.stations[&"proof2"].kind==S.Kind.BAO_PROOF,"two explicit proof slots")
	var a:=await prep(1,&"proof1")
	if a:a=await walk(1,Vector3(5.65,0,0))
	if a:a=await deliver(2,&"proof1",&"steam")
	var b:=await prep(2,&"proof2")
	if b:b=await walk(2,Vector3(-5.65,0,0))
	if b:b=await pork_delivery(1,&"proof2",&"steam_2")
	check(a and b and room.state.served==2,"2 players actual cross-handoff deliveries")
	check(V.misses==0,"no cache miss during gameplay")
	print("BAO38_GAME seconds=",room.state.elapsed," served=",room.state.served," moves=",moves," cache=",V.FOOD.size())
	check(room.motion.decks.size()==2,"real L-shaped connected deck")
	print("BAO38_FLOW ",checks," checks ",fails," failures")
	game.queue_free();await process_frame;quit(int(fails>0))
