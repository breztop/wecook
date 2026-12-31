extends "res://tests/red_wall_flow.gd"
## Shared connected-court QA. Level selection and opposing lanes are the
## only per-scene inputs; actual targets, camera, support and motion are common.
func source_level()->int:return 42
func south_lane()->float:return 1.18

func walk_seam(actor:int,from:Vector3,dest:Vector3)->bool:
	kitchen.cooks[actor].position=from
	kitchen.cooks[3-actor].position=kitchen.spawns[3-actor].position
	kitchen.cooks[actor].velocity=Vector3.ZERO
	await physics_frame
	var passed:=false
	for frame in 240:
		var d:Vector3=dest-kitchen.cooks[actor].position;d.y=0
		if d.length()<.15:passed=true;break
		kitchen.drive_actor(actor,Vector2(d.x,d.z).limit_length(),1.0/60.0)
		if kitchen.fallen(actor):break
		await physics_frame
	return passed and not kitchen.fallen(actor)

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
	# Original published bridge is one tile wide and intentionally requires sequencing.
	# Test actual support/targets plus both directions individually, not private wide bridge.
	for actor in [1,2]:
		var from:=Vector3(-3.54,.025,-1.18) if actor==1 else Vector3(3.54,.025,-1.18)
		var dest:=Vector3(3.54,0,-1.18) if actor==1 else Vector3(-3.54,0,-1.18)
		check(await walk_seam(actor,from,dest),"original bridge one cook at a time")
		# The public stock wing begins on the FillingCourt's exact north edge.
		# The private layout has a merged deck, but the same traversable lane.
		var filling:=Vector3(5.9,.025,-2.36)
		var stock:=Vector3(5.9,.025,-4.72)
		check(await walk_seam(actor,filling,stock),"physical stock crossing north")
		check(await walk_seam(actor,stock,filling),"physical stock crossing south")
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		kitchen.cooks[1].position=Vector3(-3.54,.025,-1.18)
		kitchen.cooks[2].position=Vector3(5.9,.025,-2.36)
		kitchen.camera.position=kitchen._overview
		kitchen.refresh_world()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]+"/overview.png")==OK,"actual same camera image")
		var stock_ok:=await walk_seam(2,Vector3(5.9,.025,-2.36),Vector3(5.9,.025,-4.72))
		kitchen.refresh_world()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]+"/stock.png")==OK,"actual stock crossing image")
		print("WORLD45 physical stock screenshot reached=",stock_ok)

	print(label+"_ROUTE ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
