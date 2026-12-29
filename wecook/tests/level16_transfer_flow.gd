extends SceneTree
const K:=preload("res://kitchen/world/kitchen.gd")
const S:=K.State
var fail:=0
func _initialize(): call_deferred("run")
func ck(ok:bool,label:String):
	print(label,": ",ok)
	if not ok: fail+=1
func run():
	var room:K=load("res://levels/level_16/kitchen.tscn").instantiate()
	root.add_child(room); room.start_shift(true); room.set_physics_process(false)
	await physics_frame
	var mot=room.motion
	var south=mot.get_node("South");var east=mot.get_node("East");var west=mot.get_node("West")
	var decks=[mot.get_node("North"),east,south,west]
	var cart=mot.get_node("OrbitCart")
	var margins=[INF,INF,INF,INF]
	var min_points=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
	for i in 6000:
		var at:Vector3=cart.sample(cart.total*i/6000.0).position
		for j in decks.size():
			var d=decks[j]
			var delta:Vector3=(at-d.position).abs()
			var gap=maxf(delta.x-d.extent.x-cart.extent.x,delta.z-d.extent.y-cart.extent.y)
			if gap<margins[j]:
				margins[j]=gap;min_points[j]=at
	print("MARGINS ",margins," AT ",min_points)
	for c in margins: ck(c>.05,"cart clearance")
	var corridor_free:=true
	for i in 41:
		var p:=Vector3(lerpf(-2.36,7.08,i/40.0),0,5.90)
		if mot.support(p)!=south: corridor_free=false
		for station in room.stations.values():
			if station.station_id in mot.MOVING_IDS: continue
			if station.horizontal_offset(p).length()<.29: corridor_free=false
	ck(corridor_free,"South island uninterrupted cross-island walking lane")
	# Find a time with no carts blocking either transfer ray, then use official flight.
	var tests=[
		[Vector3(-5.31,0,3.06),&"south_west_transfer",south,"West -> South"],
		[Vector3(-2.36,0,5.90),&"",west,"South -> West"],
		[Vector3(5.31,0,.33),&"",south,"East -> South"],
		[Vector3(4.72,0,4.25),&"",east,"South -> East"]
	]
	for test in tests:
		var p:Vector3=test[0];var id:StringName=test[1];var dest=test[2]
		var target:Vector3=room.stations[id].global_position if id!=&"" else (Vector3(-5.31,0,3.06) if dest==west else (Vector3(5.31,0,4.72) if dest==south else Vector3(5.31,0,-.18)))
		var direction:=Vector2(target.x-p.x,target.z-p.z).normalized()
		print(test[3]," distance ",p.distance_to(target))
		ck(mot.support(p)!=null,test[3]+" launch supported")
		var free:=true
		for station in room.stations.values():
			if station.station_id in mot.MOVING_IDS: continue
			if station.horizontal_offset(p).length()<.29: free=false
		ck(free,test[3]+" free player position")
		room.cooks[1].position=p+Vector3.UP*.025
		room.cooks[2].position=Vector3(0,.025,-5.9)
		var success:=false
		for i in 45:
			room.flight.reset()
			room.state.hands[1]=S.Item.CUT_BEEF
			if id!=&"" : room.state.slots[id].item=S.Item.EMPTY
			mot.seek(i*cart.total/45.0)
			var parcel=room.flight.aim_path(1,direction)
			if id!=&"" and parcel.station!=id: continue
			if id==&"" and (parcel.station!=&"" or mot.support(parcel.target)!=dest):continue
			if not room.flight.launch(1,direction):continue
			room.flight.advance(2.0,{})
			if id!=&"":
				success=room.state.slots[id].item==S.Item.CUT_BEEF
			else:
				for placed in room.flight.food.parcels.values():
					success = mot.support(placed.target)==dest
			if success:break
		ck(success,test[3])
	print("RESULT fails ",fail)
	quit(fail)
