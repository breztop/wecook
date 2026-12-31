extends "res://tests/arena2_priority_view.gd"
# Focus and work must keep using the canonical hold resolver, even if another
# station is closer after turning; movement out of reach cancels the clear.
func _run()->void:
	var room:=_world()
	await physics_frame
	var s:=room.duel_state()
	room.advance_work(30.1,{})
	room.cooks[1].position=room.stations[&"a_factory"].position+Vector3(0,0,1.1)
	check(room.try_interact_result(1,&"a_factory")==Shared.UseResult.APPLIED,"take obstacle")
	room.cooks[1].position=Vector3(8.26,0,1.18)
	room.cooks[1].face(Vector3.RIGHT)
	room.cooks[2].position=Vector3(12.98,0,2.36)
	await physics_frame
	check(room.target_for(room.cooks[1])==&"placement_1","carrier selects real placement")
	check(room.try_interact_result(1,&"placement_1")==Shared.UseResult.APPLIED,"place obstacle")
	room.cooks[2].position=room.obstacles[0].position+Vector3(0,0,1.1)
	room.cooks[2].face(Vector3.FORWARD)
	check(room.target_for(room.cooks[2])==&"barrier_0","normal target query chooses crate")
	var hold:Dictionary[int,StringName]={2:&"barrier_0"}
	room.advance_work(1.0,hold)
	check(s.slots[&"barrier_0"].timer>0 and room.focused[2]==&"barrier_0","hold locks actual focus")
	room.cooks[2].position=Vector3(12.98,0,2.36)
	room.advance_work(1.0,hold)
	check(hold.is_empty() and is_equal_approx(s.slots[&"barrier_0"].timer,1.0),"out of range cancels without advancing")
	print("ARENA2 focus failures ",failures)
	room.get_parent().free()
	quit(int(failures>0))
