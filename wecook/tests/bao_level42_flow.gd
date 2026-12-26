extends SceneTree
const Game:=preload("res://game/game.gd")
const Kitchen:=Game.Kitchen
const S:=Kitchen.State
const I:=S.Item
const Sync:=preload("res://network/kitchen_sync.gd")
const Pass:=preload("res://kitchen/rules/food_pass.gd")
const V:=preload("res://kitchen/world/kitchen_item_view.gd")
var room:Kitchen
var checks:=0
var fails:=0
var moves:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1;push_error("BAO42_FAIL "+label)
func walk(actor:int,target:Vector3)->bool:
	var cook:=room.cooks[actor]
	for i in 300:
		var diff:=target-cook.position;diff.y=0
		if diff.length()<.10:
			cook.velocity=Vector3.ZERO
			return true
		if room.fallen(actor):break
		room.drive_actor(actor,Vector2(diff.x,diff.z).normalized()*minf(1.0,diff.length()*6),1.0/60.0)
		room.advance_work(1.0/60.0,{})
		moves+=1
		await physics_frame
	check(false,"walk %d to %s from %s"%[actor,target,cook.position])
	return false
func go(actor:int,id:StringName)->bool:
	var station:=room.stations[id]
	var zsign:=1.0 if station.position.z<0 else -1.0
	var at:=station.position+Vector3(0,0,zsign*(station.reach_size.y*.5+.42))
	var cook:=room.cooks[actor]
	var current_low:=cook.position.z>1.77
	var target_low:=at.z>1.77
	if current_low and not target_low:
		var entry:float=-3.54 if at.x<0 else 3.54
		if not await walk(actor,Vector3(cook.position.x,0,3.1)):return false
		if not await walk(actor,Vector3(entry,0,3.1)):return false
		if not await walk(actor,Vector3(entry,0,-1.18)):return false
	if cook.position.z < -4.13 and at.z>=-4.13:
		if not await walk(actor,Vector3(5.9,0,cook.position.z)):return false
		if not await walk(actor,Vector3(5.9,0,-1.18)):return false
	if target_low:
		if not current_low:
			var entry:float=-3.54 if cook.position.x<0 else 3.54
			if cook.position.z < -4.13:
				if not await walk(actor,Vector3(5.9,0,cook.position.z)):return false
				if not await walk(actor,Vector3(5.9,0,-1.18)):return false
			if not await walk(actor,Vector3(cook.position.x,0,-1.18)):return false
			if not await walk(actor,Vector3(entry,0,-1.18)):return false
			if not await walk(actor,Vector3(entry,0,3.1)):return false
		if not await walk(actor,Vector3(cook.position.x,0,3.1)):return false
		if not await walk(actor,Vector3(at.x,0,3.1)):return false
	elif at.z < -4.13:
		if cook.position.z > -4.13:
			if not await walk(actor,Vector3(cook.position.x,0,-1.18)):return false
			if not await walk(actor,Vector3(5.9,0,-1.18)):return false
			if not await walk(actor,Vector3(5.9,0,-4.6)):return false
		if not await walk(actor,Vector3(cook.position.x,0,-4.6)):return false
		if not await walk(actor,Vector3(at.x,0,-4.6)):return false
	else:
		if not await walk(actor,Vector3(cook.position.x,0,-1.18)):return false
		if not await walk(actor,Vector3(at.x,0,-1.18)):return false
	if not await walk(actor,at):return false
	cook.face(Vector3(0,0,-zsign))
	return true
func use(actor:int,id:StringName,hold:=0.0)->bool:
	if not await go(actor,id):return false
	var ok:=room.state.can_use(actor,id) and room.try_interact(actor,id)
	check(ok,"use "+id)
	if hold>0 and ok:
		room.advance_work(hold+.012,{actor:id})
		room.refresh_world()
		await physics_frame
	return ok
func prep(actor:int,proof:StringName)->bool:
	if not await use(actor,&"flour"):return false
	if not await use(actor,&"mix",room.state.rules.mix_time):return false
	if not await use(actor,&"mix"):return false
	check(room.state.held_item(actor)==I.BAO_KNEADED,"kneaded from actual crate")
	if not await use(actor,proof):return false
	room.advance_work(S.BAO_PROOF_TIME+.01,{})
	await physics_frame
	check(room.state.slots[proof].item==I.BAO_PROOFED,"proof matured in independent slot")
	return true
func filled_delivery(actor:int,proof:StringName,steam:StringName,ingredients:Array,board:StringName,fill:int,raw:int,dish:int)->bool:
	if not await use(actor,proof):return false
	if not await use(actor,&"roll",S.BAO_ROLL_TIME):return false
	if not await use(actor,&"roll"):return false
	if not await use(actor,&"form"):return false
	if not await walk(actor,Vector3(-8.1,0,-.2)):return false
	var other:=3-actor
	for ingredient in ingredients:
		if not await use(other,ingredient):return false
		if not await use(other,board,room.state.rules.chop_time):return false
		if not await use(other,board):return false
		if ingredients.size()>1:
			if not await use(other,&"mixfill"):return false
	if ingredients.size()>1:
		if not await use(other,&"mixfill",room.state.rules.mix_time):return false
		if not await use(other,&"mixfill"):return false
	check(room.state.held_item(other)==fill,"actual filling prepared")
	if not await use(other,&"form"):return false
	if not await walk(other,Vector3(room.cooks[other].position.x,0,-1.18)):return false
	if not await walk(other,Vector3(6.7,0,-1.18)):return false
	if not await use(actor,&"form",S.BAO_FORM_TIME):return false
	if not await use(actor,&"form"):return false
	check(room.state.held_item(actor)==raw,"bun formed")
	if not await use(actor,steam):return false
	room.advance_work(room.state.rules.steam_time+.02,{})
	if not await use(actor,&"plates"):return false
	if not await use(actor,steam):return false
	check(room.state.held_item(actor)==dish,"bun plated")
	for i in 5:
		if room.state.matching_order(dish)>=0:break
		room.advance_work(5.0,{})
	return await use(actor,&"hatch")
func mantou_delivery(actor:int,proof:StringName)->bool:
	if not await use(actor,proof):return false
	if not await use(actor,&"form",S.BAO_FORM_TIME):return false
	if not await use(actor,&"form"):return false
	if not await use(actor,&"steam"):return false
	room.advance_work(room.state.rules.steam_time+.02,{})
	if not await use(actor,&"plates"):return false
	if not await use(actor,&"steam"):return false
	check(room.state.held_item(actor)==I.MANTOU_DISH,"mantou complete")
	if room.state.matching_order(I.MANTOU_DISH)<0:room.advance_work(23.0,{})
	return await use(actor,&"hatch")
func _snapshot():
	room.start_shift(true);room.set_physics_process(false)
	room.state.slots[&"proof1"].item=I.BAO_PROOFED
	room.state.hands[1]=I.BAO_WRAPPER
	for i in Pass.LIMIT:
		room.state.hands[2]=I.CUT_PORK
		var parcel:=Pass.Parcel.new();parcel.owner=2;parcel.origin=Vector3(-5,1,0);parcel.target=Vector3(-5+.05*i,0,.20)
		check(room.flight.food.launch(room.state,parcel),"max parcel fixture")
	var packet:=Sync.new(room).snapshot(3,1)
	var replica:Kitchen=load("res://levels/level_42/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	await physics_frame
	check(Sync.new(replica).apply(packet,3,0)==1,"replica accepts final chapter packet")
	check(packet.size()<=1200 and packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()>0,"packet bound")
	check(replica.state.slots[&"proof1"].item==I.BAO_PROOFED and replica.state.held_item(1)==I.BAO_WRAPPER and replica.flight.food.parcels.size()==16,"high IDs station/hand/parcel")
	for p in replica.flight.food.parcels.values():check(p.item==I.CUT_PORK,"parcel high ID")
	print("BAO42_PACKET ",packet.size(),"/",packet.decompress_dynamic(4096,FileAccess.COMPRESSION_DEFLATE).size()," bytes")
	replica.free()
func _run():
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	await process_frame
	game._select_level(41);game._start_shift(true)
	room=game.kitchen;room.set_physics_process(false)
	await physics_frame
	check(room.scene_file_path=="res://levels/level_42/kitchen.tscn","real catalog selection")
	check(room.state.rules.duration==360 and room.level_rules.recipes.size()==6 and room.co_op,"360s and six dishes")
	check(room.state.rules.validation_error().is_empty(),"rules")
	check(room.stations[&"proof1"].kind==S.Kind.BAO_PROOF and room.stations[&"proof2"].kind==S.Kind.BAO_PROOF,"two explicit proof slots")
	var a:=await prep(1,&"proof1")
	if a:a=await mantou_delivery(1,&"proof1")
	var b:=a and await prep(1,&"proof2")
	if b:b=await filled_delivery(1,&"proof2",&"steam_2",[&"pork"],&"prep",I.CUT_PORK,I.RAW_PORK_BAO,I.PORK_BAO_DISH)
	var c:=b and await prep(1,&"proof1")
	if c:c=await filled_delivery(1,&"proof1",&"steam",[&"bok",&"mush"],&"prep",I.GREEN_FILL,I.RAW_GREEN_BAO,I.GREEN_BAO_DISH)
	var d:=c and await prep(1,&"proof2")
	if d:d=await filled_delivery(1,&"proof2",&"steam_2",[&"beef",&"carrot"],&"prep2",I.BEEF_FILL,I.RAW_BEEF_CARROT_BAO,I.BEEF_CARROT_BAO_DISH)
	var e:=d and await prep(1,&"proof1")
	if e:e=await filled_delivery(1,&"proof1",&"steam",[&"shrimp"],&"prep2",I.CUT_SHRIMP,I.RAW_SHRIMP_BAO,I.SHRIMP_BAO_DISH)
	var f:=e and await prep(1,&"proof2")
	if f:f=await filled_delivery(1,&"proof2",&"steam_2",[&"onion"],&"prep2",I.CUT_SPRING_ONION,I.RAW_SCALLION_ROLL,I.SCALLION_ROLL_DISH)
	check(a and b and c and d and e and f and room.state.served==6,"2 players actual six-menu cross-handoff deliveries")
	check(V.misses==0,"no cache miss during gameplay")
	print("BAO42_GAME seconds=",room.state.elapsed," served=",room.state.served," moves=",moves," cache=",V.FOOD.size())
	check(room.motion.decks.size()==5,"real three courts / bridge connected deck")
	await _snapshot()
	print("BAO42_FLOW ",checks," checks ",fails," failures")
	game.queue_free();await process_frame;quit(int(fails>0))
