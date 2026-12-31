extends "res://tests/restaurant/party_meal.gd"
## Actual LAN movement through direction()/work() and real ACTION requests.
func route(cell:Vector2i) -> bool:
	var taken:=Map.occupied(state().stations)
	var start:=Map.grid(actor().position)
	var queue:Array[Vector2i]=[start]
	var parent:Dictionary={start:start}
	var i:=0
	while i<queue.size() and not parent.has(cell):
		var c:=queue[i];i+=1
		for d in Map.DIRECTIONS:
			var n:Vector2i=c+d
			if Map.BOUNDS.has_point(n) and not taken.has(n) and not parent.has(n):
				parent[n]=c
				queue.append(n)
	if not parent.has(cell):return false
	var path:Array[Vector2i]=[]
	while cell!=start:
		path.push_front(cell)
		cell=parent[cell]
	for n in path:
		if not await walk_to(n):return false
	return true

func face_axis(axis:Vector2):
	input.axis=axis*.22
	await tree.create_timer(.22).timeout
	input.axis=Vector2.ZERO
	await tree.create_timer(.32).timeout

func fire():
	restaurant.input_action(0,"aim_throw")
	await tree.create_timer(.15).timeout
	restaurant.input_action(0,"throw_food")

func cook() -> bool:
	if p==1:
		if not await use(station("lettuce"),func():return state().hands[1]=="lettuce","guest pick raw lettuce"):return false
		if not await route(Vector2i(-4,0)):return false
		if not await wait_for(func():return restaurant.room.chefs[0].position.distance_to(Map.world(Vector2i(-1,0)))<.35,"host in receive lane"):return false
		await face_axis(Vector2.RIGHT)
		await fire()
		if not await wait_for(func():return state().hands[0]=="lettuce" and state().hands[1]=="","host caught guest launch"):return false
		print("FLIGHT GUEST saw host catch canonical food")
		if not await wait_for(func():return restaurant.flight.flight.food.parcels.values().any(func(parcel):return parcel.age>=restaurant.flight.flight.Pass.TIME),"host threw to floor"):return false
		var parcel=restaurant.flight.flight.food.parcels.values()[0]
		var cell:=Map.grid(parcel.target)
		if not await route(cell):return false
		# Step to exact loose item inside the traversable cell.
		var target:=Vector2(parcel.target.x,parcel.target.z)
		var deadline:=Time.get_ticks_msec()+4000
		while pose().distance_to(target)>.29 and Time.get_ticks_msec()<deadline:
			input.axis=((target-pose())*1.5).limit_length(.8)
			await tree.physics_frame
		input.axis=Vector2.ZERO
		await tree.create_timer(.25).timeout
		restaurant.input_action(0,"use")
		if not await wait_for(func():return state().hands[1]=="lettuce" and restaurant.flight.flight.food.parcels.is_empty(),"guest retrieves host floor parcel"):return false
		print("FLIGHT GUEST retrieved replicated floor parcel")
	else:
		if not await route(Vector2i(-1,0)):return false
		if not await wait_for(func():return state().hands[0]=="lettuce" and state().hands[1]=="","caught remote throw"):return false
		print("FLIGHT HOST caught guest's real ACTION launch")
		await tree.create_timer(.7).timeout
		await face_axis(Vector2.DOWN)
		await fire()
		if not await wait_for(func():return restaurant.flight.flight.food.parcels.values().any(func(parcel):return parcel.age>=restaurant.flight.flight.Pass.TIME),"authoritative floor landing"):return false
		print("FLIGHT HOST floor landing ",restaurant.flight.flight.food.parcels.values()[0].target)
		if not await wait_for(func():return state().hands[1]=="lettuce" and restaurant.flight.flight.food.parcels.is_empty(),"guest picked floor",15):return false
	print("FLIGHT RESULT hands=",state().hands," parcels=",restaurant.flight.flight.food.parcels.size())
	return true
