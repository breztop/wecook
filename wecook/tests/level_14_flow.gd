extends SceneTree
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Sync := preload("res://network/kitchen_sync.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Item := Kitchen.State.Item
const Kind := Kitchen.State.Kind
var room:Kitchen
var errors:=0
var checks:=0
var movement_ticks:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:errors+=1;push_error(title)
func tick(actor:int,axis:Vector2)->void:
	room.drive_actor(actor,axis,1.0/60.0)
	room.advance_work(1.0/60.0,{})
	movement_ticks+=1
	await physics_frame
func walk(actor:int,x:float,z:float)->bool:
	var cook:=room.cooks[actor]
	var target:=Vector3(x,0,z)
	for i in 300:
		var diff:=target-cook.position;diff.y=0
		if diff.length()<.12:
			cook.velocity=Vector3.ZERO;return true
		if room.fallen(actor):break
		await tick(actor,Vector2(diff.x,diff.z).normalized()*minf(1,diff.length()*6))
	check(false,"Walk failed to %s at %s, phase %.2f"%[target,cook.position,room.state.elapsed])
	return false
func wait_bridge(index:int)->void:
	var deck=room.motion.bridges[index]
	var phase:=fposmod(room.state.elapsed+deck.delay,deck.period)
	if phase>=3.75:
		room.advance_work(deck.period-phase+0.18,{})
		await physics_frame
func region(x:float)->int:
	return 0 if x< -8.25 else 2 if x>4.71 else 1
func go(actor:int,zone:int,x:float,z:float)->bool:
	var cook:=room.cooks[actor]
	if not await walk(actor,cook.position.x,0):return false
	while region(cook.position.x)!=zone:
		var here:=region(cook.position.x)
		var going_east:=zone>here
		var bridge:=here if going_east else here-1
		var shore:float
		var to:float
		if bridge==0:
			shore=-8.85 if going_east else -4.13;to=-4.13 if going_east else -8.85
		else:
			shore=-.59 if going_east else 5.31;to=5.31 if going_east else -.59
		if not await walk(actor,shore,0):return false
		await wait_bridge(bridge)
		if not await walk(actor,to,0):return false
	if not await walk(actor,x,0):return false
	return await walk(actor,x,z)
func use(actor:int,key:StringName)->bool:
	var st:=room.stations[key]
	var at:Vector3=st.position+Vector3.BACK*1.03
	if st.position.x< -12.0:at=st.position+Vector3.RIGHT*1.03
	elif st.position.x>12.0:at=st.position+Vector3.LEFT*1.03
	elif st.position.z>2.95:at=st.position+Vector3.FORWARD*1.03
	if not await go(actor,region(st.position.x),at.x,at.z):return false
	var ok:=room.state.can_use(actor,key) and room.try_interact(actor,key)
	var slot=room.state.slots[key]
	check(ok,"Use %s (%s), held=%s slot=%s"%[key,st.position,Kitchen.State.ITEM_NAMES[room.state.held_item(actor)],Kitchen.State.ITEM_NAMES[slot.item]])
	return ok
func hold(actor:int,key:StringName,seconds:float)->void:
	var holds:Dictionary[int,StringName]={actor:key}
	room.advance_work(seconds+.02,holds)
	await physics_frame
func _run()->void:
	room=load("res://levels/level_14/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	var count:Dictionary={}
	for st in room.stations.values():count[st.kind]=int(count.get(st.kind,0))+1
	check(count[Kind.PREP]==2 and count[Kind.PAN]==2 and count[Kind.COUNTER]==5,"Only requested prep x2, pan x2 and five purposeful countertop slots")
	check(room.stations.size()==21 and room.state.rules.allow_falls and room.motion.water_gaps,"21 real stations, no fake hidden stations and normal water physics")
	check(room.stations[&"prep"].position.x>4.72 and room.stations[&"prep_2"].position.x>4.72 and room.stations[&"pan"].position.x<0 and room.stations[&"pan_2"].position.x<0,"Right prep and middle cook islands")
	check(room.motion.get_node("Floor0").tiles==Vector2i(4,5) and room.motion.get_node("Floor1").tiles==Vector2i(4,5) and room.motion.get_node("Floor2").tiles==Vector2i(7,5),"Small small large layout")
	# Closed drawbridge causes ordinary host-authoritative fall and respawn.
	var cook:=room.cooks[1]
	room.motion.seek(7.0);room.state.elapsed=7.0
	cook.position=Vector3(-6.49,0,0);room.state.hands[1]=Item.BEEF
	room.drive_actor(1,Vector2.ZERO,1.0/60.0)
	check(room.fallen(1) and room.state.held_item(1)==Item.EMPTY and room.state.food_discarded==1,"Real closed bridge fall, dropped ingredient and host recovery")
	room.advance_work(room.state.rules.respawn_seconds+.01,{})
	check(not room.fallen(1) and room.motion.support(cook.position)!=null,"Original timed respawn returns to a safe spawn")
	# Loose food on a retracting deck also splashes, not teleported.
	room.motion.seek(5.8);room.state.elapsed=5.8
	var parcel:=Pass.Parcel.new();parcel.item=Item.CUT_BEEF;parcel.owner=1;parcel.target=Vector3(-6.49,0,0);parcel.age=Pass.TIME+.01
	room.flight.food.parcels[1]=parcel;room.advance_work(.4,{})
	check(not room.flight.food.parcels.has(1),"Loose food splashes when the bridge retracts")
	# Both new client/server station arrays use the existing sync schema.
	room.start_shift(true);room.set_physics_process(false);room.advance_work(7.25,{})
	var sync:=Sync.new(room);var packet:=sync.snapshot(1,1)
	var replica=load("res://levels/level_14/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	var copy:=Sync.new(replica)
	check(sync.stations==copy.stations and copy.apply(packet,1,0)==1 and absf(replica.motion.clock-7.25)<.002 and packet.size()<=1200,"Actual independent replica accepts new same-version station ordering")
	replica.free()
	# Visual-only floating scenery, takes its phase from the same host clock.
	var scenery=room.motion.landscape
	var before:Vector3=scenery.floats[0].node.position
	room.motion.seek(3.0)
	check(scenery.floats.size()==6 and before.distance_to(scenery.floats[0].node.position)>.04,"Boat and buoys animate from room clock")
	# Actual solo traversal. No manual position resets or inventory shortcuts
	# after the new shift begins. Load bun, chop beef on right, cook returned
	# beef in the middle, bring plated bun back to pan and serve at right.
	room.start_shift(false,true);room.set_physics_process(false)
	await physics_frame
	var ok:=await use(1,&"bun")
	if ok:ok=await use(1,&"work")
	if ok:ok=await use(1,&"beef")
	if ok:ok=await use(1,&"prep")
	if ok:await hold(1,&"prep",room.state.rules.chop_time);ok=await use(1,&"prep")
	if ok:ok=await use(1,&"pan")
	if ok:ok=await use(1,&"plates_2")
	if ok:ok=await use(1,&"work")
	if ok:
		if room.state.slots[&"pan"].timer<room.state.rules.cook_time:room.advance_work(room.state.rules.cook_time-room.state.slots[&"pan"].timer+.02,{})
		ok=await use(1,&"pan")
	if ok:ok=await use(1,&"hatch")
	check(ok and room.state.served==1 and room.state.food_burned==0 and room.state.elapsed<room.state.rules.ticket_lifetime,"One complete solo burger with real physics movement, no teleport")
	print("level14 actual solo: ",room.state.served," served; ",room.state.elapsed,"s, ",movement_ticks," actual movement ticks")
	room.free();print("level14 small-small-large: ",checks," checks, ",errors," failures");quit(int(errors>0))
