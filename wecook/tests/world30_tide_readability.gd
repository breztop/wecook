extends "res://tests/red_wall_flow.gd"
const Sync:=preload("res://network/kitchen_sync.gd")
func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_27/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	var tide=kitchen.motion
	var old_locale:=TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	for stamp in [0.0,3.0,5.0,8.0,10.0,12.0,15.0,20.0,30.0,35.0,39.0,40.0]:
		tide.seek(stamp);kitchen.refresh_world()
		for actor in [1,2]:
			regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
			var actual:=targets_for(actor)
			var count:=0
			for station in kitchen.stations.values():
				if not station.visible:continue
				count+=1
				check(actual.has(station.station_id),"phase %.1f P%d target %s"%[stamp,actor,station.station_id])
			check(actual.size()==count,"hidden catch not targetable")
			print("WORLD30 phase ",stamp," P",actor," ",actual.size(),"/",count)
	tide.seek(0.0)
	check(tide.gauge.text=="Rising tide 20 s\nOpen sites 9/9","low tide shows all nine exposed sites")
	tide.seek(20.0)
	check(tide.gauge.text=="Falling tide 20 s\nOpen sites 0/9","high tide shows zero exposed sites")
	TranslationServer.set_locale("zh_CN")
	tide.seek(20.0)
	check("退潮" in tide.gauge.text,"Chinese tide sign uses packaged translation")
	TranslationServer.set_locale("en")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	var max_gap:float=-INF
	var seen:=0
	for i in range(401):
		var t:=i*.1
		kitchen.state.elapsed=t
		for station in tide.pickups:kitchen.state.slots[station.station_id].timer=t
		tide.seek(t);kitchen.refresh_world()
		for station in tide.pickups:
			if station.submerged or station.item_view.get_child_count()==0:continue
			var p:Vector3=station.item_view.get_child(0).global_position
			var gap:float=p.x-tide.shoreline_x(p.z,t)
			max_gap=maxf(max_gap,gap)
			seen+=1
			check(gap<-.249,"exposed moving animal stays on dry side")
	print("WORLD30_CATCH sampled ",seen," max centre minus shore ",max_gap)
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	var crab=kitchen.stations[&"crab_2"]
	var cutoff:float=tide.seconds_until_close(crab.position,0.0)
	var stamp:=cutoff-1.5
	kitchen.state.elapsed=stamp;tide.seek(stamp)
	crab.render_slot(kitchen.state,2)
	check(crab.warning_label.visible and crab.warning_label.text=="Water in 2s","focused catch warns of actual impending cutoff")
	check(crab.selection.mesh is TorusMesh and not crab.selection.material_override.emission_enabled,"thin non-glowing ring retained")
	crab.render_slot(kitchen.state,0)
	check(not crab.warning_label.visible and not crab.status.visible,"no warning clutter on unfocused animal")
	tide.seek(cutoff+.02);crab.render_slot(kitchen.state,2)
	check(crab.submerged and not crab.visible,"actual cutoff hides catch")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	check(await walk_to(2,func():return Vector3(5.4,0,1.8),2.2),"P2 physically walks onto the exposed beach")
	kitchen.cooks[2].face(Vector3.LEFT)
	check(kitchen.target_for(kitchen.cooks[2])==&"clam_0","arrival selects live clam")
	check(kitchen.try_interact(2,&"clam_0"),"real clam collected")
	for tick in 40:
		kitchen.advance_work(.5,{})
		kitchen.drive_actor(2,Vector2.ZERO,1.0/60.0)
		await physics_frame
	check(tide.support(kitchen.cooks[2].position)!=null and not kitchen.fallen(2),"shrinking beach carries real chef inland safely")
	check(kitchen.state.held_item(2)==Item.DIRTY_CLAM,"retreat preserves actual catch")
	check(tide.gauge.text.ends_with("0/9"),"high tide counts exposed sites independent of held catch")
	var guest:Kitchen=load("res://levels/level_27/kitchen.tscn").instantiate()
	root.add_child(guest);guest.start_shift(true);guest.set_physics_process(false)
	check(Sync.new(guest).apply(Sync.new(kitchen).snapshot(1,1),1,0)==1,"same original snapshot shape")
	check(guest.motion.gauge.text==tide.gauge.text,"guest gauge reflects authoritative clock")
	guest.free()
	TranslationServer.set_locale(old_locale)
	print("WORLD30_TIDE ",checks," checks ",failures," failures")
	kitchen.free()
	quit(int(failures>0))
