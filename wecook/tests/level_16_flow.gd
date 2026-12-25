extends SceneTree
const Kitchen:=preload("res://kitchen/world/kitchen.gd")
const Sync:=preload("res://network/kitchen_sync.gd")
const Item:=Kitchen.State.Item
var room:Kitchen
var checks:=0
var errors:=0
var ticks:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:errors+=1;push_error(title)
func tick(actor:int,axis:Vector2)->void:
	room.drive_actor(actor,axis,1.0/60.0);room.advance_work(1.0/60.0,{});ticks+=1
	await physics_frame
func walk(actor:int,x:float,z:float)->bool:
	var cook:=room.cooks[actor];var goal:=Vector3(x,0,z)
	for i in 300:
		var delta:=goal-cook.position;delta.y=0
		if delta.length()<.12:cook.velocity=Vector3.ZERO;return true
		await tick(actor,Vector2(delta.x,delta.z).normalized()*minf(1,delta.length()*5.5))
	check(false,"Walk failed "+str(goal)+" from "+str(cook.position));return false
func cart_walk(actor:int,local:=Vector2.ZERO)->bool:
	var cook:=room.cooks[actor];var cart=room.motion.cart
	for i in 200:
		var goal:Vector3=cart.position+Vector3(local.x,0,local.y)
		var d:=goal-cook.position;d.y=0
		if d.length()<.13 and room.motion.support(cook.position)==cart:cook.velocity=Vector3.ZERO;return true
		await tick(actor,Vector2(d.x,d.z).normalized()*minf(1,d.length()*5.5))
	return false
func dock(deck:Node3D,outer:bool)->Vector3:
	var c:=deck.position
	match str(deck.name):
		"North":return Vector3(c.x,0,-10.62 if outer else -3.54)
		"South":return Vector3(c.x,0,10.62 if outer else 3.54)
		"East":return Vector3(11.21 if outer else 4.13,0,c.z)
		_:return Vector3(-11.21 if outer else -4.13,0,c.z)
func shore(deck:Node3D,cart_at:Vector3)->Vector3:
	var c:Vector3=deck.position
	if deck.name in ["North","South"]:
		return Vector3(clampf(cart_at.x,c.x-deck.extent.x+.68,c.x+deck.extent.x-.68),0,c.z+signf(cart_at.z-c.z)*(deck.extent.y-.40))
	return Vector3(c.x+signf(cart_at.x-c.x)*(deck.extent.x-.40),0,clampf(cart_at.z,c.z-deck.extent.y+.68,c.z+deck.extent.y-.68))
func next_dock(deck:Node3D,minimum:float)->Dictionary:
	var cart=room.motion.cart;var start:=room.state.elapsed+minimum
	var inner:=dock(deck,false);var outer:=dock(deck,true)
	for i in ceili((cart.total+1)/.035):
		var t:=start+i*.035
		var p:Vector3=cart.sample(t).position
		if absf(p.y)>.01:continue
		var target:Vector3=inner if deck.name=="North" or p.distance_to(inner)<p.distance_to(outer) else outer
		if deck.name in ["North","South"]:
			if absf(p.z-target.z)<.012 and absf(p.x-deck.position.x)<.62:return {"time":t,"at":p}
		elif absf(p.x-target.x)<.012 and absf(p.z-deck.position.z)<.62:return {"time":t,"at":p}
	return {}
func route_inside(actor:int,deck:Node3D,target:Vector3)->bool:
	# Axis-aligned routes keep between the two rows of fixed worktops.
	var cook:=room.cooks[actor];var center:=deck.position
	var vertical:bool=deck.name in ["North","South"]
	if vertical:
		if not await walk(actor,center.x,cook.position.z):return false
		if not await walk(actor,center.x,target.z):return false
		return await walk(actor,target.x,target.z)
	if deck.name=="West" and absf(cook.position.z)>1.4:
		if not await walk(actor,center.x,cook.position.z):return false
		if not await walk(actor,center.x,center.z):return false
	elif not await walk(actor,cook.position.x,center.z):return false
	if not await walk(actor,target.x,center.z):return false
	return await walk(actor,target.x,target.z)
func wait_until(actor:int,t:float,riding:bool)->void:
	if riding:
		while room.state.elapsed<t:
			await tick(actor,Vector2.ZERO)
	else:
		room.advance_work(maxf(.001,t-room.state.elapsed),{})
		await physics_frame
func board(actor:int,deck:Node3D)->bool:
	var cart=room.motion.cart
	var choice:=next_dock(deck,1.2)
	if choice.is_empty():check(false,"Dock not found");return false
	var at:Vector3=choice.at
	var goal:=shore(deck,at)
	if not await route_inside(actor,deck,goal):return false
	# If we reached the island edge just before the alignment, wait at the
	# platform instead of teleporting onto the cart.
	var t:float=choice.time
	if room.state.elapsed>t+.2:
		choice=next_dock(deck,.15);at=choice.at;goal=shore(deck,at)
		if not await route_inside(actor,deck,goal):return false
		t=choice.time
	await wait_until(actor,maxf(room.state.elapsed,t-.14),false)
	var result:=await cart_walk(actor)
	check(result,"Physical board from "+str(deck.name)+" at "+str(room.state.elapsed))
	return result
func disembark(actor:int,deck:Node3D)->bool:
	var choice:=next_dock(deck,.02)
	if choice.is_empty():check(false,"Disembark dock not found");return false
	await wait_until(actor,maxf(room.state.elapsed,float(choice.time)-.12),true)
	var cook:=room.cooks[actor];var cart=room.motion.cart
	for i in 160:
		if room.motion.support(cook.position)==deck:
			cook.velocity=Vector3.ZERO
			check(true,"Physical disembark "+str(deck.name))
			return true
		var goal:=shore(deck,cart.position)
		var diff:=goal-cook.position;diff.y=0
		await tick(actor,Vector2(diff.x,diff.z).normalized())
	check(false,"Physical disembark "+str(deck.name))
	return false
func use(actor:int,key:StringName)->bool:
	var station=room.stations[key];var current=room.motion.support(room.cooks[actor].position)
	var cart=room.motion.cart
	if key in room.motion.MOVING_IDS:
		if current!=cart:
			if not await board(actor,current):return false
		var local:Vector3=station.position-cart.position
		if not await cart_walk(actor,Vector2(signf(local.x)*.21,signf(local.z)*.21)):return false
	else:
		var deck=room.motion.support(station.position)
		if current==cart:
			if not await disembark(actor,deck):return false
		elif current!=deck:
			if not await board(actor,current):return false
			if not await disembark(actor,deck):return false
		var at:Vector3=station.position
		if deck.name=="North":
			if station.position.x < -3.0:at.x+=1.03
			else:at.z+=1.03
		elif deck.name=="South":at.x+=1.03 if station.position.x<deck.position.x else -1.03
		else:at.z+=1.03 if station.position.z<deck.position.z else -1.03
		if not await route_inside(actor,deck,at):return false
	var ok:=room.state.can_use(actor,key) and room.try_interact(actor,key)
	check(ok,"Actual station use %s at %.2fs; held %d, slot %d"%[key,room.state.elapsed,room.state.held_item(actor),room.state.slots[key].item]);return ok
func hold(actor:int,key:StringName,seconds:float)->void:
	var h:Dictionary[int,StringName]={actor:key};room.advance_work(seconds+.025,h);await physics_frame
func _run()->void:
	room=load("res://levels/level_16/kitchen.tscn").instantiate();root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	var cart=room.motion.cart
	check(cart.riders.size()==4 and room.motion.tracks.is_empty(),"Exactly four real moving worktables on one cart; no conveyor")
	check(cart.points[0].distance_to(cart.points[-1])<.001 and cart.total>20,"Continuous closed trajectory")
	var centered:=true;var nw:=false;var se:=false
	for i in cart.points.size():
		var point:Vector3=cart.points[i]
		centered=centered and absf(point.y)<.001
		if cart.sections[i]==3:nw=nw or (point.x < -5.0 and point.z < -4.0)
		if cart.sections[i]==1:se=se or (point.x > 5.0 and point.z > 4.0)
	check(centered and nw and se,"Flat track with distinct NW entry and SE exit")
	for deck in room.motion.decks:
		if deck==cart:continue
		check(not next_dock(deck,0.0).is_empty(),"Every island connected to continuous circuit")
	var cook:=room.cooks[1]
	# Put four real held products onto the moving cart; no visual-only props.
	room.motion.seek(12.0);room.state.elapsed=12.0;cook.position=cart.position.slide(Vector3.UP)
	for i in 4:
		var key:StringName=cart.riders[i]
		var food:int=[Item.CUT_BEEF,Item.CUT_LETTUCE,Item.CUT_CHEESE,Item.BUN][i]
		room.state.hands[1]=food
		check(room.try_interact(1,key) and room.state.slots[key].item==food,"Real cart counter accepts held ingredient")
	var exit_at:=0.0
	for i in cart.points.size():
		if cart.sections[i]==1:exit_at=cart.times[i];break
	room.state.elapsed=exit_at;room.motion.seek(exit_at)
	cook.position=cart.position.slide(Vector3.UP)
	check(room.motion.height(cook.position)==0 and room._can_reach(cook,&"bench_2"),"Rider stays at gameplay height and cart interaction remains valid")
	var sync:=Sync.new(room);var packet:=sync.snapshot(1,1)
	var replica=load("res://levels/level_16/kitchen.tscn").instantiate();root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	var copy:=Sync.new(replica)
	check(copy.apply(packet,1,0)==1 and replica.motion.cart.position.distance_to(cart.position)<.002 and replica.state.slots[&"bench_2"].item==Item.CUT_BEEF and packet.size()<=1200,"Separate replica restores flat position and cargo via ordinary snapshot")
	replica.free()
	# Walk aboard, carry bun across the loops, chop, cook and serve physically.
	room.start_shift(false,false);room.set_physics_process(false);await physics_frame
	var ok:=await use(1,&"bun")
	if ok:ok=await use(1,&"bench_3")
	if ok:ok=await use(1,&"beef")
	if ok:ok=await use(1,&"bench_2")
	if ok:ok=await use(1,&"bench_2")
	if ok:ok=await use(1,&"prep")
	if ok:await hold(1,&"prep",room.state.rules.chop_time);ok=await use(1,&"prep")
	if ok:ok=await use(1,&"pan")
	if ok:room.advance_work(room.state.rules.cook_time+.025,{});await physics_frame;ok=await use(1,&"pan")
	if ok:ok=await use(1,&"bench_2")
	if ok:ok=await use(1,&"plates")
	if ok:ok=await use(1,&"bench_3")
	if ok:ok=await use(1,&"bench_2")
	# Keep the completed burger through the next west contact if the earlier
	# order expired while moving around the full orbital circuit.
	if ok:
		while room.state.matching_order(room.state.held_item(1))<0 and room.state.elapsed<room.state.rules.duration-5:
			await tick(1,Vector2.ZERO)
		ok=await use(1,&"hatch")
	check(ok and room.state.served==1 and room.state.food_burned==0,"Actual solo physical orbit game serves one burger")
	print("level16 orbit: ",checks," checks, ",errors," failures; served ",room.state.served," score ",room.state.score," time ",room.state.elapsed," physical ticks ",ticks)
	room.free();quit(int(errors>0))
