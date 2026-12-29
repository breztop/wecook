extends "res://tests/seafood_flow_base.gd"
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Sync := preload("res://network/kitchen_sync.gd")

func _run() -> void:
	kitchen = load("res://levels/level_27/kitchen.tscn").instantiate()
	root.size = Vector2i(1280,720)
	root.add_child(kitchen)
	kitchen.start_shift(true)
	kitchen.set_physics_process(false)
	await physics_frame
	var tide = kitchen.motion
	var s := kitchen.state
	# Actual throw from dry beach, pickup can later be covered by water.
	kitchen.cooks[1].position=Vector3(3,0.025,0)
	kitchen.cooks[2].position=kitchen.spawns[1].position
	s.hands[1]=Item.CUT_FISH
	check(kitchen.flight.launch(1,Vector2.RIGHT),"launch onto dry sand")
	kitchen.advance_work(.5,{})
	check(kitchen.flight.food.parcels.size()==1,"food lands on dry sand")
	var parcel: Pass.Parcel = kitchen.flight.food.parcels.values()[0]
	var target := parcel.target
	check(tide.support(target)!=null,"landing on exposed beach")
	kitchen.advance_work(22.0,{})
	check(tide.support(target)==null,"rising tide covers landing point")
	check(kitchen.flight.food.parcels.is_empty(),"tide removes submerged loose food")
	kitchen.cooks[1].position=Vector3(8.0,.025,0)
	kitchen.drive_actor(1,Vector2.ZERO,1.0/60.0)
	check(tide.support(kitchen.cooks[1].position)!=null and not kitchen.fallen(1),"rising tide carries player to shore")
	kitchen.cooks[2].position=Vector3(6.7,.025,-.75)
	check(not kitchen.try_interact(2,&"lobster_0"),"submerged pickup is not interactable")
	# A low-tide catch must not be replenished on the exposed beach.
	kitchen.start_shift(true)
	kitchen.cooks[2].position=Vector3(4.2,.025,-2.4)
	check(kitchen.try_interact(2,&"crab_0"),"actual crab collected")
	check(s.held_item(2)==Item.DIRTY_CRAB and s.slots[&"crab_0"].item==Item.EMPTY,"capture depletes slot")
	kitchen.advance_work(4.0,{})
	check(s.slots[&"crab_0"].item==Item.EMPTY,"dry depleted slot waits even on accelerated work")
	# Hand the first crab through the shared wash, cut, steam and plate path.
	_use(&"washseafood2",0.0,2)
	_use(&"washseafood2",State.RINSE_TIME,2)
	_use(&"washseafood2",0.0,2)
	_use(&"prep2",s.rules.chop_time,2)
	_use(&"prep2",0.0,2)
	_use(&"handoff2",0.0,2)
	_use(&"handoff2",0.0,1)
	_use(&"steam1",0.0,1)
	kitchen.advance_work(s.rules.steam_time+.01,{})
	kitchen.refresh_world()
	_use(&"cleanplates",0.0,1)
	_use(&"steam1",0.0,1)
	_use(&"serve",0.0,1)
	check(s.served==1,"two-player actual crab delivery")
	# Although a slot refills under water, a player cannot use it until exposed.
	kitchen.advance_work(maxf(0,22.5-s.elapsed),{})
	check(s.slots[&"crab_0"].item==Item.DIRTY_CRAB and kitchen.stations[&"crab_0"].submerged,"crab is replenished underwater")
	var replica: Kitchen = load("res://levels/level_27/kitchen.tscn").instantiate()
	root.add_child(replica)
	replica.start_shift(true)
	replica.set_physics_process(false)
	check(Sync.new(replica).apply(Sync.new(kitchen).snapshot(1,1),1,0)==1,"existing replication accepts tide")
	check(replica.stations[&"crab_0"].submerged and replica.state.slots[&"crab_0"].item==s.slots[&"crab_0"].item,"replica sees same hidden refill")
	replica.free()
	kitchen.advance_work(22.5,{})
	check(not kitchen.stations[&"crab_0"].submerged and s.slots[&"crab_0"].item==Item.DIRTY_CRAB,"receding tide exposes new catch")
	# Verify all seafood sources have a usable window, not just 1–2 seconds.
	for station in tide.pickups:
		var dry := 0
		for tick in range(180):
			if station.position.x <= tide.shoreline_x(station.position.z,tick*.25)-tide.CATCH_MARGIN:
				dry+=1
		check(dry>=32,"usable exposed window "+str(station.station_id))
	# All fixed kitchen stations remain accessible at every tide stage.
	for t in [0.0,11.25,22.5,34.0,45.0]:
		tide.seek(t)
		kitchen.refresh_world()
		kitchen.set_view(0)
		kitchen.set_zoom(3)
		for station in kitchen.stations.values():
			if station.has_method("set_submerged"): continue
			check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"overview "+str(station.station_id))
			if t in [0.0,22.5]: check(_accessible(station.station_id),"fixed station reachable "+str(station.station_id))
		for actor in [1,2]:
			kitchen.set_view(actor)
			kitchen.set_zoom(0)
			for at in [Vector3(-8.7,0,0),Vector3(3.3,0,0),Vector3(tide.shoreline_x(0,t)-.35,0,0)]:
				kitchen.cooks[actor].position=at
				kitchen.camera.position=kitchen._camera_target()
				check(root.get_visible_rect().grow(-20).has_point(kitchen.camera.unproject_position(at+Vector3.UP*.5)),"personal view")
	kitchen.start_shift(true)
	check(kitchen.motion.clock==0.0 and not kitchen.stations[&"crab_0"].submerged,"restart dry beach")
	kitchen.free()
	print("LEVEL27 TIDE ",checks," checks ",failures," failures")
	quit(int(failures>0))
