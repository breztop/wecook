extends "res://tests/conveyor_large_flow.gd"

func use_side(id:StringName,actor:int,duration:=0.0)->void:
	regions[actor]=reachable(kitchen,kitchen.cooks[actor].position)
	use_connected(id,actor,duration)

func portal_cross(actor:int,index:int,start:Vector3)->void:
	kitchen.cooks[actor].position=start
	var entry:Vector3=kitchen.motion.portals[index]
	var destination:Vector3=kitchen.motion.portals[index^1]
	var direction:=Vector2(entry.x-start.x,entry.z-start.z).normalized()
	for i in 90:
		tick(actor,direction)
		if kitchen.cooks[actor].position.distance_to(destination)<.65:break
	check(kitchen.cooks[actor].position.distance_to(destination)<.65,"walk through portal %d"%index)

func portal_flow()->void:
	use_side(&"pasta",1)
	use_side(&"stove",1)
	use_side(&"tomato",1)
	use_side(&"prep",1,kitchen.state.rules.chop_time)
	use_side(&"prep",1)
	portal_cross(1,0,Vector3(-4.13,.025,-1.77))
	check(kitchen.state.held_item(1)==Item.CUT_TOMATO,"portal retains carried ingredient")
	use_side(&"pan",1)
	use_side(&"plates",2)
	portal_cross(2,1,Vector3(4.13,.025,-1.77))
	kitchen.advance_work(maxf(kitchen.state.rules.cook_time,kitchen.state.rules.boil_time)+.05,{})
	kitchen.refresh_world()
	use_side(&"stove",2)
	check(kitchen.state.held_item(2)==Item.PASTA_DISH,"plate transported across portal and filled")
	portal_cross(2,2,Vector3(-1.77,.025,2.9) if kitchen.flight._clear(Vector3(-1.77,0,2.9)) else Vector3(-2.95,.025,1.77))
	use_side(&"pan",2)
	use_side(&"hatch",2)
	check(kitchen.state.served==1,"dual cook portal pasta delivered")
	for time in [179.,181.]:
		kitchen.motion.seek(time)
		check(kitchen.motion.stage_lights.size()==2,"phase lights retained")
		for lamp in kitchen.motion.stage_lights:
			check(lamp.light_color==Color("6bddff" if time>=180 else "ffb254"),"180-second light change retained")

func _run()->void:
	root.size=Vector2i(1280,720)
	for n in [30]:
		kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
		await physics_frame
		var all:Dictionary={}
		var targets:Dictionary={}
		for time in [0.,3.,6.,9.]:
			kitchen.motion.seek(time)
			var starts:Array[Vector3]=[kitchen.spawns[1].position,kitchen.spawns[2].position]
			for start in starts:
				var cells:=reachable(kitchen,start)
				all.merge(cells)
				for cell in cells:
					var at:=Vector3(cell.x*.59,.025,cell.y*.59)
					for station in kitchen.stations.values():
						if station.horizontal_offset(at).length()>kitchen.REACH:continue
						kitchen.cooks[1].position=at
						kitchen.cooks[1].face((station.position-at).slide(Vector3.UP).normalized())
						if kitchen.target_for(kitchen.cooks[1])==station.station_id:targets[station.station_id]=true
		kitchen.motion.seek(0)
		kitchen.set_view(0);kitchen.set_zoom(3)
		for station in kitchen.stations.values():
			var accessible:=false
			for cell in all:
				if station.horizontal_offset(Vector3(cell.x*.59,0,cell.y*.59)).length()<=kitchen.REACH:
					accessible=true;break
			check(accessible and targets.has(station.station_id),"L%d targetable %s"%[n,station.station_id])
			check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(station.item_view.global_position)),"L%d overview %s"%[n,station.station_id])
		kitchen.start_shift(true)
		kitchen.set_physics_process(false)
		portal_flow()
		kitchen.free()
	print("KEEP CROSSING ",checks," checks ",failures," failures")
	quit(int(failures>0))
