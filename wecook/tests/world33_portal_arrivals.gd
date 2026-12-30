extends "res://tests/red_wall_flow.gd"
const STARTS:=[Vector3(-4.13,.025,-1.77),Vector3(4.13,.025,-1.77),Vector3(-2.95,.025,1.77),Vector3(6.49,.025,2.95)]

func _run():
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_30/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	var total:Dictionary={}
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var targets:=targets_for(actor)
		total.merge(targets)
		print("WORLD33 P",actor," connected ",regions[actor].size()," target ",targets.size())
	for s in kitchen.stations.values():check(total.has(s.station_id),"actual target "+s.station_id)
	for index in 4:
		var gate=kitchen.motion.get_node("Portal%d"%index)
		check(gate.get_node("PairLetter").text==("A" if index<2 else "B"),"visible letter pairs independent of color")
		kitchen.start_shift(true);kitchen.set_physics_process(false)
		var entrant:=1 if index%2==0 else 2
		var occupant:=3-entrant
		var entry:Vector3=kitchen.motion.portals[index]
		var destination:Vector3=kitchen.motion.portals[index^1]
		var start:Vector3=STARTS[index]
		var dir:=Vector2(entry.x-start.x,entry.z-start.z).normalized()
		kitchen.cooks[entrant].position=start
		kitchen.cooks[occupant].position=destination+Vector3.UP*.025
		kitchen.state.hands[entrant]=Item.CUT_TOMATO
		await physics_frame
		var arrived:=false
		for tick in 120:
			kitchen.drive_actor(entrant,dir,1.0/60)
			kitchen.drive_actor(occupant,Vector2.ZERO,1.0/60)
			kitchen.advance_work(1.0/60,{})
			if (kitchen.cooks[entrant].position.x>0)!=(entry.x>0):
				arrived=true;break
			await physics_frame
		check(arrived,"occupied gate %d still permits crossing"%index)
		var landed:Vector3=kitchen.cooks[entrant].position
		var other:Vector3=kitchen.cooks[occupant].position
		var sep:float=(landed-other).slide(Vector3.UP).length()
		print("WORLD33 occupied gate ",index," landing ",landed," separate ",sep)
		check(sep>=.64,"separate whole capsules at arrival")
		check((other-destination).slide(Vector3.UP).length()<.015,"stationary teammate not pushed")
		check(kitchen.motion.support(landed)!=null and kitchen.flight._clear(landed),"actual dry collision-clear landing")
		check(kitchen.state.held_item(entrant)==Item.CUT_TOMATO,"portal preserves carried ingredient")
		check(not kitchen.motion.portal_entry_allowed(kitchen.cooks[entrant],index^1),"fallback briefly prevents immediate return")
		kitchen.motion.seek(kitchen.motion.clock+.3)
		check(kitchen.motion.portal_entry_allowed(kitchen.cooks[entrant],index^1),"return is restored after cooldown")
		kitchen.start_shift(true)
		check(kitchen.motion.portal_locks.is_empty(),"restart clears arrival locks")
	# Opposite simultaneous input travels both ways, not into a duplicate
	# occupied position. Advance actual physics on both bodies each tick.
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	kitchen.cooks[1].position=STARTS[0]
	kitchen.cooks[2].position=STARTS[1]
	await physics_frame
	for tick in 90:
		var a:=Vector2.ZERO if kitchen.cooks[1].position.x>0 else Vector2.UP
		var b:=Vector2.ZERO if kitchen.cooks[2].position.x<0 else Vector2.LEFT
		kitchen.drive_actor(1,a,1.0/60)
		kitchen.drive_actor(2,b,1.0/60)
		kitchen.advance_work(1.0/60,{})
		if kitchen.cooks[1].position.x>0 and kitchen.cooks[2].position.x<0:break
		await physics_frame
	check(kitchen.cooks[1].position.x>0 and kitchen.cooks[2].position.x<0,"simultaneous opposite gate crossing remains possible")
	check(not kitchen.fallen(1) and not kitchen.fallen(2),"no water fall during exchange")
	kitchen.free()
	print("WORLD33_PORTALS ",checks," checks ",failures," failures")
	quit(int(failures>0))
