extends "res://tests/world27_cove_pipeline.gd"
# The requested changes are exact grid positions, not a route minimization.
func position_is(id:StringName,x:float,z:float)->void:
	var p:Vector3=kitchen.stations[id].position
	check(is_equal_approx(p.x,x) and is_equal_approx(p.z,z),"requested station position "+id)

const Footprint:=preload("res://tests/support/fixture_footprint.gd")
# Scope: only the requested named positions and enabled cardinal solid box
# footprints of these three scenes. Unsupported solid shapes require review;
# Area3D/trigger shapes are explicit exclusions. Visual alignment is audited
# separately from physics overlap using the fixed camera.
func all_targets()->void:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	var ids:=kitchen.stations.keys()
	var coverage:Dictionary={}
	var boxes:=0;var areas:=0;var disabled:=0;var reviews:Array=[]
	for id in ids:
		var result:=Footprint.scan(kitchen.stations[id]);coverage[id]=result
		boxes+=result.boxes.size();areas+=result.areas.size();disabled+=result.disabled.size()
		for msg in result.review:reviews.append(str(id)+": "+msg)
		check(result.complete,"supported solid coverage or explicit review: "+str(id)+" "+str(result.review))
	print("LAYOUT COVERAGE boxes ",boxes," trigger ",areas," disabled ",disabled," review ",reviews," visual alignment separate")
	for i in ids.size():
		check(not approaches[ids[i]].is_empty(),"physical approach "+ids[i])
		for j in range(i+1,ids.size()):
			check(kitchen.stations[ids[i]].position.distance_to(kitchen.stations[ids[j]].position)>.05,"no coincident station centers")
			for a in coverage[ids[i]].boxes:
				for b in coverage[ids[j]].boxes:
					var inter:Rect2=a.rect.intersection(b.rect)
					check(inter.size.x<=.025 or inter.size.y<=.025,"actual box footprint overlap: "+ids[i]+" / "+ids[j])
	var p2:=kitchen.spawns[2].position
	check(regions[1].has(Vector2i(roundi(p2.x/.59),roundi(p2.z/.59))),"both spawns physically connected")

func _run()->void:
	for n in [22,23,24]:
		kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
		all_targets()
		match n:
			22:
				position_is(&"prep",-3.54,2.95);position_is(&"assembly",1.18,4.13)
				check(kitchen.stations.size()==20 and kitchen.state.rules.auto_plates and kitchen.state.rules.duration==180.0,"original rule stock/timing")
			23:
				position_is(&"serve_bench_left",5.31,-.59);position_is(&"serve_bench_middle",6.49,-.59)
				check(kitchen.stations.size()==23 and kitchen.state.rules.auto_plates and kitchen.state.rules.duration==180.0,"two added normal tables, unchanged rules")
				for id in [&"serve_bench_left",&"serve_bench_middle"]:
					check(kitchen.state.slots[id].kind==State.Kind.COUNTER,"actual usable new counter")
			24:
				position_is(&"rinse",-4.13,-4.13);position_is(&"sink",6.49,4.13)
				position_is(&"returns",4.13,4.13);position_is(&"drain",5.31,4.13)
				position_is(&"waste",-4.13,5.31)
				for i in 4:
					var id: StringName=[&"bench5",&"bench6",&"bench3",&"bench4"][i]
					position_is(id,-4.13,.59+i*1.18)
					check(kitchen.state.slots[id].kind==State.Kind.COUNTER,"actual usable aligned counter")
				check(kitchen.stations.size()==21 and not kitchen.state.rules.auto_plates and kitchen.state.rules.duration==240.0,"original finite plates and timing")
		print("USER LAYOUT ",n+3," ",kitchen.stations.size()," stations ",regions[1].size()," connected cells")
		kitchen.free();await physics_frame
	print("USER LAYOUT ",checks," checks ",failures," failures")
	quit(int(failures>0))
