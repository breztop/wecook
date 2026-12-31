extends "res://tests/world31_finale_lan.gd"
## Two actual peers, real movement and recipe operations, both sides of old x=±16m
## range. No injected positions/clock, no alternate production codec.
const PlayerSync := preload("res://network/player_sync.gd")
const Party := preload("res://network/party_session.gd")

func build_safe()->void:
	safe.clear()
	super.build_safe()

func codec()->void:
	check(Party.VERSION==36,"new compatible room version")
	for player in game.lan.players:
		var schema:NLSchema=player.sync.schema
		var field:NLField=schema.fields[schema.index_of("pos")]
		check(field.lo==-32 and field.hi==32 and field.bits==15 and field.tolerance<=.002,"actual player sync field half range and precision")
		check(schema.fields.size()==8 and schema.fields[1].name=="yaw" and schema.fields[7].name=="impacts","unchanged actual field order")
		var baseline:Array=[Vector2.ZERO,.63,Vector2(1.3,-.8),9,23,34,Vector2(.7,-.5),8]
		for p in [Vector2(-32,32),Vector2(-19.47,19.47),Vector2(-17.11,-18.29),Vector2(17.11,18.29),Vector2(-16.001,16.001),Vector2(16,-16),Vector2(.123,-.229),Vector2(32,-32)]:
			var value:Array=baseline.duplicate();value[0]=p
			var w:=NLBitWriter.new();schema.encode_full(w,value)
			var decoded:=schema.decode_full(NLBitReader.new(w.to_bytes()))
			var ep:Vector2=decoded[0]-p
			check(absf(ep.x)<=.0011 and absf(ep.y)<=.0011,"actual full schema position accuracy "+str(p))
			check(absf(float(decoded[1])-.63)<.011 and Vector2(decoded[2]).distance_to(baseline[2])<.02 and decoded[3]==9 and decoded[4]==23 and decoded[5]==34 and Vector2(decoded[6]).distance_to(baseline[6])<.025 and decoded[7]==8,"all following full snapshot fields align")
			w=NLBitWriter.new();schema.encode_delta(w,value,baseline)
			var delta:=schema.decode_delta(NLBitReader.new(w.to_bytes()),baseline)
			ep=Vector2(delta[0])-p
			check(absf(ep.x)<=.0011 and absf(ep.y)<=.0011 and delta[7]==8 and delta[3]==9,"actual delta preserves position and trailing fields")
		var old:=NLField.make_vec2("pos",16.0,.002)
		var old_w:=NLBitWriter.new();old.write(old_w,Vector2(-19.47,19.47))
		check(old.read(NLBitReader.new(old_w.to_bytes()))==Vector2(-16,16) and old.bits==14,"actual legacy codec clamps original map bounds")
		print("RANGE SCHEMA actor ",player.actor," half ",field.hi," bits ",field.bits," step ",field.tolerance," old_bits ",old.bits)

func local_outer(sign_value:float,label:String)->bool:
	var p:Vector3=room.cooks[actor].position
	var raw:Vector2=game.lan.players[actor-1].pos
	var visual:Vector3=room.cooks[actor].avatar.global_position
	var ok:=sign_value*p.x>16.5 and sign_value*raw.x>16.5 and sign_value*visual.x>16.4 and motion.support(p)!=null
	print("RANGE LOCAL ",label," actor=",actor," body=",p," raw=",raw," visual=",visual," supported=",motion.support(p)!=null," t=",room.state.elapsed)
	return ok

func peer_outer(sign_value:float,label:String,limit:=35000)->bool:
	var i:=3-actor
	var ok:=await until_done(func():
		var p:Vector3=room.cooks[i].position
		var raw:Vector2=game.lan.players[i-1].pos
		var visual:Vector3=room.cooks[i].avatar.global_position
		return sign_value*p.x>16.5 and sign_value*raw.x>16.5 and sign_value*visual.x>16.4 and absf(visual.x-p.x)<.35 and motion.support(p)!=null,limit)
	var p:Vector3=room.cooks[i].position
	var raw:Vector2=game.lan.players[i-1].pos
	var visual:Vector3=room.cooks[i].avatar.global_position
	print("RANGE PEER ",label," observer=",actor," peer=",i," body=",p," raw=",raw," visual=",visual," supported=",motion.support(p)!=null," ok=",ok," t=",room.state.elapsed)
	return ok

func host_flow()->void:
	codec()
	check(await auto_take(&"beachfisha",Item.DIRTY_FISH),"real old outer beach fish")
	check(local_outer(-1,"host west"),"host west beyond old clamp")
	await create_timer(3.0).timeout
	check(await auto_rinse(&"rinse1",Item.DIRTY_FISH,Item.FISH),"real fish rinsed")
	check(await auto_cut(&"cut1",Item.CUT_FISH),"real fish cut")
	check(await auto_take(&"plates1",Item.FISH_PLATE),"real sashimi plated")
	check(await auto_target(&"serve1"),"real first service")
	await action()
	check(await until_done(func():return room.state.served==1),"first menu dish served")
	check(await auto_wash(1),"first actual paired wash")
	check(await go(Vector2i(0,-10)),"host clears west pathway")
	check(await peer_outer(-1,"guest west"),"host sees guest actual west beyond old clamp")
	check(await until_done(func():return room.state.elapsed>=182.4,220000),"natural tide transition")
	check(room.state.slots[&"pooltransfer3"].item==Item.DIRTY_SHRIMP and room.state.slots[&"docktransfer3"].item==Item.EMPTY,"actual food handoff migration")
	check(await auto_take(&"rice",Item.RICE),"host obtains actual rice")
	check(await auto_target(&"ricecook1"),"host actual rice stove")
	await action()
	check(await until_done(func():return room.state.slots[&"ricecook1"].item==Item.POT_RAW),"real rice cooking")
	check(await until_done(func():return room.state.slots[&"preptransfer2"].item==Item.CUT_SHRIMP,90000),"guest actual cut shrimp nearby")
	check(await peer_outer(1,"guest east",30000),"host sees guest east body/raw/visual beyond old clamp")
	check(await auto_take(&"preptransfer2",Item.CUT_SHRIMP),"host receives guest real handoff")
	check(await auto_take(&"plates1",Item.SHRIMP_PLATE),"host actual shrimp plate")
	check(await auto_take(&"ricecook1",Item.SHRIMP_SUSHI_DISH),"real sushi assembly")
	check(await until_done(func():return room.state.matching_order(Item.SHRIMP_SUSHI_DISH)>=0,30000),"actual new menu order")
	check(await auto_target(&"serve1"),"real second service")
	await action()
	check(await until_done(func():return room.state.served==2),"second actual service")
	build_safe();check(await go(Vector2i(30,-12)),"host walks actual east north deck")
	check(local_outer(1,"host east"),"host east body/raw/visual beyond old clamp")
	check(await until_done(func():return room.state.plates_washed==2 and room.state.slots[&"drain_second"].stack==1,75000),"guest physical second sink wash")
	print("RANGE HOST actual east finish ",room.cooks[1].position," t=",room.state.elapsed)

func guest_flow()->void:
	codec()
	check(await peer_outer(-1,"host west",30000),"guest sees host west beyond old clamp")
	check(await until_done(func():return room.state.served>=1,90000),"host first actual service")
	check(await auto_take(&"beachshrimpb",Item.DIRTY_SHRIMP),"guest outer original shrimp source")
	check(local_outer(-1,"guest west"),"guest can physically reach old-clamped source")
	# Stationary interval lets both prediction and remote presentation settle.
	await create_timer(8.0).timeout
	check(await auto_place(&"docktransfer3",Item.DIRTY_SHRIMP),"guest actual outgoing table")
	check(await auto_take(&"beachshrimpc",Item.DIRTY_SHRIMP),"guest actual carried ingredient")
	check(await go(Vector2i(-24,-12)),"guest waits on original left beach")
	check(await until_done(func():return room.state.elapsed>=182.4,200000),"guest natural tide clock")
	check(room.cooks[2].position.x>9 and room.state.held_item(2)==Item.DIRTY_SHRIMP,"actual authority migration retains hand")
	check(room.state.slots[&"pooltransfer3"].item==Item.DIRTY_SHRIMP and room.state.slots[&"docktransfer3"].item==Item.EMPTY,"actual migrated table stock")
	check(await auto_rinse(&"rinse2",Item.DIRTY_SHRIMP,Item.SHRIMP),"real guest rinse")
	check(await auto_cut(&"cut2",Item.CUT_SHRIMP),"actual guest cutting")
	check(await auto_place(&"preptransfer2",Item.CUT_SHRIMP),"actual guest handoff")
	build_safe();check(await go(Vector2i(30,12)),"guest walks actual east south deck")
	check(local_outer(1,"guest east"),"guest east body/raw/visual beyond old clamp")
	check(await until_done(func():return room.state.served==2,75000),"guest sees actual second service")
	check(await peer_outer(1,"host east",35000),"guest sees host east raw/body/visual beyond old clamp")
	check(await auto_wash(1,&"wash2",&"drain_second"),"guest physical second sink wash")
	print("RANGE GUEST actual second sink finish ",room.state.elapsed)
