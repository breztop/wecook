extends "res://tests/seafood_flow_base.gd"

func reachable(room: Kitchen,start:Vector3)->Dictionary:
	var origin:=Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue:Array[Vector2i]=[origin]
	var found:Dictionary={origin:true}
	var tested:Dictionary={origin:true}
	var i:=0
	while i<queue.size():
		var here:=queue[i];i+=1
		for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next:Vector2i=here+step
			if tested.has(next):continue
			tested[next]=true
			var p:=Vector3(next.x*.59,0,next.y*.59)
			if room.motion.support(p) and room.flight._clear(p):
				found[next]=true;queue.append(next)
	return found

# Physics-driven route checks use the real drive/carry path, not scripted
# teleportation between islands. The fast clock only skips idle initial time.
func tick(actor:int,axis:Vector2)->void:
	kitchen.drive_actor(actor,axis,1.0/60.0)
	kitchen.advance_work(1.0/60.0,{})

func walk_to(actor:int,target:Callable,max_seconds:float)->bool:
	for i in range(ceili(max_seconds*60)):
		var at:Vector3=target.call()
		var d:Vector3=at-kitchen.cooks[actor].position
		var direction:=Vector2(d.x,d.z)
		if direction.length()<.16:
			tick(actor,Vector2.ZERO)
			return true
		tick(actor,(direction*2.4).limit_length())
		if kitchen.fallen(actor):return false
	return false

func wait_to(actor:int,seconds:float)->void:
	while kitchen.state.elapsed<seconds:
		tick(actor,Vector2.ZERO)

func relay_route()->void:
	kitchen.start_shift(true)
	kitchen.set_physics_process(false)
	# Real two-cook preparation via the shared mixer, with ingredients
	# brought from the north and east stock zones.
	_use(&"flour",0.0,2)
	_use(&"mixer",0.0,2)
	_use(&"egg",0.0,1)
	_use(&"mixer",0.0,1)
	_use(&"honey",0.0,2)
	_use(&"prep",kitchen.state.rules.chop_time,2)
	_use(&"prep",0.0,2)
	_use(&"mixer",0.0,2)
	kitchen.advance_work(kitchen.state.rules.mix_time+.01,{})
	kitchen.refresh_world()
	_use(&"mixer",0.0,1)
	check(kitchen.state.held_item(1)==Item.RAW_HONEY_CAKE,"shared mixer prepares honey cake batter")
	kitchen.cooks[1].position=Vector3(-7.5,.025,0)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	kitchen.advance_work(maxf(0,18.0-kitchen.state.elapsed),{})
	var a=kitchen.motion.get_node("Platform0")
	var b=kitchen.motion.get_node("Platform1")
	var c=kitchen.motion.get_node("Platform2")
	check(await walk_to(1,func():return a.position+Vector3(-2.3,0,0),1.5),"board left shuttle from kitchen")
	check(kitchen.motion.support(kitchen.cooks[1].position)==a,"player supported by left shuttle")
	check(await walk_to(1,func():return a.position+Vector3(2.35,0,0),2.0),"walk across left shuttle")
	wait_to(1,23.8)
	check(await walk_to(1,func():return Vector3(2.8,0,2.1),1.0),"walk from left shuttle to middle shuttle")
	check(kitchen.motion.support(kitchen.cooks[1].position)==b,"middle shuttle supports actor")
	wait_to(1,29.0)
	check(await walk_to(1,func():return Vector3(3.54,0,-3.55),1.3),"middle shuttle docks at north kitchen")
	check(kitchen.motion.support(kitchen.cooks[1].position)==kitchen.motion.get_node("Floor1"),"north work zone reached")
	check(kitchen.state.held_item(1)==Item.RAW_HONEY_CAKE,"non-throwable prepared batter retained across moving deck route")
	print("RELAY north reached at ",kitchen.state.elapsed," pos ",kitchen.cooks[1].position)
	# Then the north kitchen can reach delivery island, via the other two shuttles.
	_use(&"oven",0.0,1)
	_use(&"bench",0.0,1)
	kitchen.advance_work(kitchen.state.rules.bake_time+.01,{})
	kitchen.refresh_world()
	_use(&"plates",0.0,1)
	_use(&"oven",0.0,1)
	check(kitchen.state.held_item(1)==Item.HONEY_CAKE_DISH,"baked and plated on north island")
	check(await walk_to(1,func():return Vector3(3.9,0,-3.54),1.8),"walk to north boarding point")
	wait_to(1,42.0)
	check(await walk_to(1,func():return Vector3(3.9,0,-2.1),1.1),"board middle shuttle from north")
	wait_to(1,47.9)
	check(await walk_to(1,func():return Vector3(4.3,0,3.6),1.4),"middle to delivery shuttle")
	check(kitchen.motion.support(kitchen.cooks[1].position)==c,"delivery shuttle supports actor")
	check(await walk_to(1,func():return c.position+Vector3(1.85,0,-.6),1.2),"approach eastern edge")
	wait_to(1,54.0)
	check(await walk_to(1,func():return Vector3(9.44,0,4.12),1.0),"walk from shuttle to delivery island")
	check(kitchen.motion.support(kitchen.cooks[1].position)==kitchen.motion.get_node("Floor4"),"delivery island reached")
	check(kitchen.state.held_item(1)==Item.HONEY_CAKE_DISH,"plated dish preserved after all transfers")
	_use(&"bench_11",0.0,1)
	_use(&"bench_11",0.0,2)
	kitchen.advance_work(maxf(0,56.01-kitchen.state.elapsed),{})
	_use(&"hatch",0.0,2)
	check(kitchen.state.served==1,"actual two-cook honey cake delivery after all ferry crossings")
	kitchen.start_shift(true)
	kitchen.cooks[1].position=Vector3(-7.5,.025,-.59)
	kitchen.cooks[2].position=kitchen.spawns[2].position
	kitchen.state.hands[1]=Item.FISH
	check(kitchen.flight.launch(1,Vector2.RIGHT),"throw into open water")
	kitchen.advance_work(.5,{})
	check(kitchen.flight.food.parcels.is_empty(),"food landing in real water disappears")
func layout_check(n:int)->void:
	kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	var seen:=reachable(kitchen,kitchen.cooks[1].position)
	print("L",n," P1 ",seen.size())
	var p2:=reachable(kitchen,kitchen.cooks[2].position)
	print("L",n," P2 ",p2.size())
	if n==32:
		seen.merge(p2)
		seen.merge(reachable(kitchen,Vector3(5.9,0,-4.13)))
	else:
		check(seen.size()==p2.size(),"both cooks reach shared kitchen")
	kitchen.set_view(0);kitchen.set_zoom(3)
	for station in kitchen.stations.values():
		var target:=Vector2i(roundi(station.position.x/.59),roundi(station.position.z/.59))
		var access:=false
		for dx in range(-4,5):
			for dz in range(-4,5):
				var cell:=target+Vector2i(dx,dz)
				if seen.has(cell) and station.horizontal_offset(Vector3(cell.x*.59,0,cell.y*.59)).length() <= kitchen.REACH:
					access=true
		check(access,"L%d reachable %s"%[n,station.station_id])
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"L%d overview %s"%[n,station.station_id])
	for actor in [1,2]:
		kitchen.set_view(actor);kitchen.set_zoom(0)
		for cell in seen:
			if cell.x%8!=0 or cell.y%8!=0:continue
			kitchen.cooks[actor].position=Vector3(cell.x*.59,0,cell.y*.59)
			kitchen.camera.position=kitchen._camera_target()
			check(root.get_visible_rect().grow(-20).has_point(kitchen.camera.unproject_position(kitchen.cooks[actor].global_position+Vector3.UP*.5)),"L%d close view P%d %s"%[n,actor,cell])
	if n==32:
		var a=kitchen.motion.get_node("Platform0");var b=kitchen.motion.get_node("Platform1")
		var contact:=false
		for i in range(160):
			kitchen.motion.seek(i*.25)
			if a.area().grow(.0001).intersects(b.area()):
				contact=true
		check(contact,"P0/P1 have a usable docking interval")
		for cycle in [0.0,12.0,24.0]:
			kitchen.motion.seek(cycle)
			check(a.area().grow(.0001).intersects(b.area()),"central ferry rendezvous each 12s")
			kitchen.motion.seek(cycle+6.0)
			check(a.area().grow(.0001).intersects(kitchen.motion.get_node("Floor2").area()),"left ferry rendezvous each 12s")
			check(b.area().grow(.0001).intersects(kitchen.motion.get_node("Floor1").area()),"north ferry rendezvous each 12s")
			check(kitchen.motion.get_node("Platform2").area().grow(.0001).intersects(kitchen.motion.get_node("Floor4").area()),"east ferry rendezvous each 12s")
		await relay_route()
	if n==36:
		kitchen.start_shift(true)
		kitchen.set_physics_process(false)
		var s:=kitchen.state
		_use(&"tomato",0.0,1)
		_use(&"prep",s.rules.chop_time,1)
		_use(&"prep",0.0,1)
		_use(&"bench",0.0,1)
		_use(&"plates_2",0.0,2)
		_use(&"bench",0.0,2)
		_use(&"lettuce",0.0,1)
		_use(&"prep",s.rules.chop_time,1)
		_use(&"prep",0.0,1)
		_use(&"bench",0.0,1)
		_use(&"bench",0.0,2)
		_use(&"hatch",0.0,2)
		check(s.served==1,"first tomato salad delivered")
		# Garden salad shares three sliced vegetables, all from actual stock.
		_use(&"tomato",0.0,1)
		_use(&"prep",s.rules.chop_time,1)
		_use(&"prep",0.0,1)
		_use(&"bench",0.0,1)
		_use(&"plates_2",0.0,2)
		_use(&"bench",0.0,2)
		_use(&"lettuce",0.0,1)
		_use(&"prep",s.rules.chop_time,1)
		_use(&"prep",0.0,1)
		_use(&"bench",0.0,1)
		_use(&"bench",0.0,2)
		_use(&"cucumber",0.0,1)
		_use(&"prep",s.rules.chop_time,1)
		_use(&"prep",0.0,1)
		_use(&"bench",0.0,1)
		_use(&"bench",0.0,2)
		_use(&"hatch",0.0,2)
		check(s.served==2 and s.round_index()==1 and s.orders.size()==4,"first round done and next seafood menu unlocks")
	kitchen.free()

func _run()->void:
	root.size=Vector2i(1280,720)
	for n in [32,36]:await layout_check(n)
	print("LARGE LATE ",checks," checks ",failures," failures")
	quit(int(failures>0))
