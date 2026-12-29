extends "res://tests/conveyor_large_flow.gd"

func cake_flow()->void:
	use_connected(&"flour",1)
	use_connected(&"mixer",1)
	use_connected(&"egg",2)
	use_connected(&"mixer",2)
	use_connected(&"honey",1)
	use_connected(&"prep",1,kitchen.state.rules.chop_time)
	use_connected(&"prep",1)
	use_connected(&"mixer",1)
	kitchen.advance_work(kitchen.state.rules.mix_time+.02,{})
	kitchen.refresh_world()
	use_connected(&"mixer",1)
	check(kitchen.state.held_item(1)==Item.RAW_HONEY_CAKE,"honey batter uses real mixer")
	use_connected(&"bench_6",1)
	kitchen.advance_work(1.35+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"bench_10"].item==Item.RAW_HONEY_CAKE,"short conveyor carries batter")
	use_connected(&"bench_10",2)
	use_connected(&"oven",2)
	use_connected(&"bench_7",2) # store bowl
	kitchen.advance_work(kitchen.state.rules.bake_time+.02,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(&"oven",2)
	check(kitchen.state.held_item(2)==Item.HONEY_CAKE_DISH,"cake plated")
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"two cooks deliver cake from restored wing")
	use_connected(&"bench_7",1)
	use_connected(&"mixer",1)
	check(kitchen.state.slots[&"mixer"].item==Item.BOWL,"reusable bowl returned")

func burger_flow()->void:
	use_connected(&"beef",2)
	use_connected(&"prep",2,kitchen.state.rules.chop_time)
	use_connected(&"prep",2)
	use_connected(&"pan",2)
	kitchen.advance_work(kitchen.state.rules.cook_time+.02,{})
	kitchen.refresh_world()
	use_connected(&"plates",2)
	use_connected(&"pan",2)
	use_connected(&"work",2)
	use_connected(&"bun",1)
	use_connected(&"work",1)
	use_connected(&"work",2)
	check(kitchen.state.held_item(2)==Item.BURGER_DISH,"burger built from two cooks")
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"burger delivered")

func pizza_flow(tray:StringName,oven:StringName,actor:int,extra:StringName=&"")->void:
	var other:=3-actor
	use_connected(&"dough",actor)
	use_connected(&"prep_2",actor,kitchen.state.rules.chop_time)
	use_connected(&"prep_2",actor)
	use_connected(tray,actor)
	use_connected(&"tomato",other)
	use_connected(&"prep",other,kitchen.state.rules.chop_time)
	use_connected(&"prep",other)
	use_connected(tray,other)
	use_connected(&"cheese",actor)
	use_connected(&"prep_2",actor,kitchen.state.rules.chop_time)
	use_connected(&"prep_2",actor)
	use_connected(tray,actor)
	if not extra.is_empty():
		use_connected(extra,other)
		use_connected(&"prep",other,kitchen.state.rules.chop_time)
		use_connected(&"prep",other)
		use_connected(tray,other)
	use_connected(tray,actor)
	use_connected(oven,actor)
	kitchen.advance_work(kitchen.state.rules.bake_time+.02,{})
	kitchen.refresh_world()
	use_connected(&"plates",other)
	use_connected(oven,other)
	var expected:=Item.PIZZA_DISH if extra.is_empty() else Item.SALAMI_PIZZA_DISH if extra==&"sausage" else Item.CHICKEN_PIZZA_DISH
	check(kitchen.state.held_item(other)==expected,"pizza cooked & plated: "+str(extra))
	var before:=kitchen.state.served
	use_connected(&"hatch",other)
	check(kitchen.state.served==before+1,"pizza delivered")
	use_connected(oven,actor)
	use_connected(tray,actor)
	check(kitchen.state.slots[tray].item==Item.TRAY_0,"empty tray returned")

func _run()->void:
	root.size=Vector2i(1280,720)
	for n in [31,34]:
		kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
		await physics_frame
		regions={}
		for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		check(regions[1]==regions[2],"both cooks share connected kitchen")
		var targets:Dictionary={}
		for cell in regions[1]:
			var at:=Vector3(cell.x*.59,.025,cell.y*.59)
			for station in kitchen.stations.values():
				if station.horizontal_offset(at).length()>kitchen.REACH:continue
				kitchen.cooks[1].position=at
				kitchen.cooks[1].face((station.position-at).slide(Vector3.UP).normalized())
				if kitchen.target_for(kitchen.cooks[1])==station.station_id:targets[station.station_id]=true
		kitchen.set_view(0);kitchen.set_zoom(3)
		for station in kitchen.stations.values():
			check(targets.has(station.station_id),"targetable "+station.station_id)
			check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
		for actor in [1,2]:
			kitchen.set_view(actor);kitchen.set_zoom(0)
			for cell in regions[actor]:
				if cell.x%8!=0 or cell.y%8!=0:continue
				kitchen.cooks[actor].position=Vector3(cell.x*.59,0,cell.y*.59)
				kitchen.camera.position=kitchen._camera_target()
				check(root.get_visible_rect().grow(-20).has_point(kitchen.camera.unproject_position(kitchen.cooks[actor].global_position+Vector3.UP*.5)),"individual camera")
		kitchen.start_shift(true)
		kitchen.set_physics_process(false)
		kitchen.set_view(0);kitchen.set_zoom(3)
		# Exercise real actor movement through the new outer aisle.
		if n==31:
			kitchen.cooks[1].position=Vector3(-4.13,.025,-.59)
			check(await walk_to(1,func():return Vector3(-9.44,0,-.59),2.0),"west service aisle can be walked")
			kitchen.cooks[2].position=Vector3(4.13,.025,-.59)
			check(await walk_to(2,func():return Vector3(9.0,0,-.59),2.0),"east delivery aisle can be walked")
			cake_flow()
		else:
			kitchen.cooks[2].position=Vector3(6.49,.025,1.18)
			check(await walk_to(2,func():return Vector3(8.85,0,1.18),1.5),"east rear work aisle can be walked")
			check(kitchen.state.slots[&"bench_8"].item==Item.TRAY_0 and kitchen.state.slots[&"bench_12"].item==Item.TRAY_0,"two functional pizza trays")
			burger_flow()
			for i in 3:
				kitchen.advance_work(maxf(0,112.0+i*28.0-kitchen.state.elapsed)+.01,{})
				pizza_flow(&"bench_8" if i%2==0 else &"bench_12",&"oven" if i%2==0 else &"oven_2",1 if i%2==0 else 2,[&"", &"sausage", &"chicken"][i])
		# The fire device still switches on/off on the original clock.
		for fire in kitchen.motion.fires:
			kitchen.motion.seek(fposmod(1.0-fire.delay,fire.period))
			check(not fire.active_fire,"burner inactive at low phase")
			kitchen.motion.seek(fposmod(fire.period*.6-fire.delay,fire.period))
			check(fire.active_fire and kitchen.motion.flow(fire.position+Vector3.RIGHT*.8).length()>0,"burner active and repels")
		# A throw through the exposed edge falls instead of snapping back to a table.
		kitchen.start_shift(true)
		kitchen.set_physics_process(false)
		kitchen.cooks[1].position=Vector3(-9.44,0,-.59) if n==31 else Vector3(-8.85,0,4.72)
		kitchen.state.hands[1]=Item.BEEF
		check(kitchen.flight.launch(1,Vector2.DOWN if n==31 else Vector2.LEFT),"throw across open air")
		kitchen.advance_work(.6,{})
		check(kitchen.flight.food.parcels.is_empty() and kitchen.state.held_item(1)==Item.EMPTY,"food falling into sky disappears L%d parcels=%d hand=%s"%[n,kitchen.flight.food.parcels.size(),kitchen.state.held_item(1)])
		var scenery=kitchen.motion.get_node("Scenery")
		kitchen.motion.seek(0.0)
		var cloud_before:Vector3=scenery.cloud_field.rows[0].position
		var rig=kitchen.motion.get_node("Platform0").suspension[0]
		var balloon_before:Vector3=rig.balloon.position
		kitchen.motion.seek(8.0)
		check(scenery.cloud_field.rows[0].position.distance_to(cloud_before)>1.0,"cloud bank advances with shared time")
		check(rig.balloon.position.distance_to(balloon_before)>.05,"balloon visual sway")
		for j in 2:
			var tangent:float=-1.0 if j==0 else 1.0
			var a:Vector3=rig.anchor+Vector3(tangent*.10,0,0)
			var b:Vector3=rig.balloon.position+Vector3(tangent*.16,.08,0)
			var cable:MeshInstance3D=rig.cables[j]
			check((cable.position+cable.transform.basis.z*.5).distance_to(a)<.001 and (cable.position-cable.transform.basis.z*.5).distance_to(b)<.001,"cable endpoints follow animated basket")
		kitchen.free()
	print("SKY FLOW ",checks," checks ",failures," failures")
	quit(int(failures>0))
