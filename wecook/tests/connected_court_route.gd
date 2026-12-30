extends "res://tests/red_wall_flow.gd"
## Shared connected-court QA. Level selection and opposing lanes are the
## only per-scene inputs; actual targets, camera, support and motion are common.
func source_level()->int:return 39
func south_lane()->float:return 1.18

func _run()->void:
	root.size=Vector2i(1280,720)
	var chapter:=source_level()
	var label:="WORLD%d"%(chapter+3)
	kitchen=load("res://levels/level_%02d/kitchen.tscn"%chapter).instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	var a:=targets_for(1)
	var b:=targets_for(2)
	print(label+" reachable=",regions[1].size(),"/",regions[2].size()," targets=",a.size(),"/",b.size()," stations=",kitchen.stations.size())
	for station in kitchen.stations.values():
		if not a.has(station.station_id) or not b.has(station.station_id):
			print(label+" blocked ",station.station_id," ",a.has(station.station_id),"/",b.has(station.station_id))
		check(a.has(station.station_id) and b.has(station.station_id),"either cook reaches "+station.station_id)
	kitchen.set_view(0);kitchen.set_zoom(3)
	for station in kitchen.stations.values():
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+station.station_id)
	# Walk simultaneously in opposing lanes: no fall and no forced detour
	# through the steaming court or the other player's workbench.
	kitchen.cooks[1].position=Vector3(-3.54,.025,-1.18)
	kitchen.cooks[2].position=Vector3(3.54,.025,south_lane())
	kitchen.cooks[1].velocity=Vector3.ZERO
	kitchen.cooks[2].velocity=Vector3.ZERO
	await physics_frame
	var destination:=[Vector3(3.54,0,-1.18),Vector3(-3.54,0,south_lane())]
	var done:=[false,false]
	for frame in 240:
		for actor in [1,2]:
			var d:Vector3=destination[actor-1]-kitchen.cooks[actor].position
			d.y=0
			done[actor-1]=d.length()<.15
			kitchen.drive_actor(actor,Vector2.ZERO if done[actor-1] else Vector2(d.x,d.z).limit_length(),1.0/60.0)
		if kitchen.fallen(1) or kitchen.fallen(2):break
		if done.all(func(v):return v):break
		await physics_frame
	check(done.all(func(v):return v) and not kitchen.fallen(1) and not kitchen.fallen(2),"two physically passing cooks in the central lanes")
	print(label+"_ROUTE ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
