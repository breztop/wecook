extends "res://tests/bao_flow_base.gd"

func _snapshot():
	# Isolated full packet fixture after play: no gameplay score manipulation.
	room.start_shift(true);room.set_physics_process(false)
	room.state.slots[&"proof1"].item=I.BAO_PROOFED
	room.state.hands[1]=I.BAO_WRAPPER
	for i in Pass.LIMIT:
		room.state.hands[2]=I.CUT_PORK
		var parcel:=Pass.Parcel.new();parcel.owner=2;parcel.origin=Vector3(0,1,0);parcel.target=Vector3(.05*i,0,.20)
		check(room.flight.food.launch(room.state,parcel),"full parcel fixture")
	var sync:=Sync.new(room);var packet:=sync.snapshot(3,1)
	var replica:Kitchen=load("res://levels/level_37/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	await physics_frame
	var copy:=Sync.new(replica)
	check(copy.apply(packet,3,0)==1,"replica accepts compressed packet")
	check(packet.size()<=1200 and packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()>0,"packet within 1200/4096")
	check(replica.state.slots[&"proof1"].item==I.BAO_PROOFED and replica.state.held_item(1)==I.BAO_WRAPPER and replica.flight.food.parcels.size()==16,"station/held/loose preserve high IDs")
	for p in replica.flight.food.parcels.values():check(p.item==I.CUT_PORK,"parcel retains uint >255")
	print("BAO37_PACKET ",packet.size()," decompressed=",packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()," parcels=",replica.flight.food.parcels.size())
	replica.free()
func _run():
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	await process_frame
	game._select_level(36);game._start_shift(true)
	room=game.kitchen;room.set_physics_process(false)
	await physics_frame
	check(room.scene_file_path=="res://levels/level_37/kitchen.tscn","real catalog selection")
	check(room.state.rules.duration==180 and room.level_rules.recipes.size()==1 and room.co_op,"180s and one dish")
	check(room.state.rules.validation_error().is_empty(),"rules")
	check(room.stations[&"proof1"].kind==S.Kind.BAO_PROOF and room.stations[&"proof2"].kind==S.Kind.BAO_PROOF,"two explicit proof slots")
	var a:=await prep(1,&"proof1")
	if a:a=await walk(1,Vector3(5.65,0,0))
	if a:a=await deliver(2,&"proof1",&"steam")
	var b:=await prep(2,&"proof2")
	if b:b=await walk(2,Vector3(-5.65,0,0))
	if b:b=await deliver(1,&"proof2",&"steam_2")
	check(a and b and room.state.served==2,"2 players actual cross-handoff deliveries")
	check(V.misses==0,"no cache miss during gameplay")
	print("BAO37_GAME seconds=",room.state.elapsed," served=",room.state.served," moves=",moves," cache=",V.FOOD.size())
	await _snapshot()
	print("BAO37_FLOW ",checks," checks ",fails," failures")
	game.queue_free();await process_frame;quit(int(fails>0))
