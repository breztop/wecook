extends "res://tests/shared_duel_flow.gd"
# Canonical plate combination is unaffected while a temporary barrier is up.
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
	check(room.try_interact_result(1,&"placement_1")==Shared.UseResult.APPLIED,"rival places obstruction")
	s.interact(2,&"b_plates")
	s.interact(2,&"b_work_3")
	s.interact(2,&"b_fish")
	s.interact(2,&"b_prep")
	var work:Dictionary[int,StringName]={2:&"b_prep"}
	s.advance(s.rules.chop_time+.01,work)
	s.interact(2,&"b_prep")
	check(s.resolve_hand(2,&"b_work_3")==State.HandAction.COMBINE,"real canonical plate combination while blocked")
	s.interact(2,&"b_work_3")
	check(s.held_item(2)==State.Item.EMPTY and s.slots[&"b_work_3"].item==State.Item.FISH_PLATE,"dish preserved on counter")
	room.cooks[2].position=room.obstacles[0].position+Vector3(0,0,1.1)
	check(room.try_interact_result(2,&"barrier_0")==Shared.UseResult.HOLD,"free hand can clear")
	var hold:Dictionary[int,StringName]={2:&"barrier_0"}
	room.advance_work(3.1,hold)
	check(s.lifetimes[0]==0 and s.slots[&"b_work_3"].item==State.Item.FISH_PLATE,"clearing preserves staged dish")
	s.interact(2,&"b_plates")
	check(s.resolve_hand(2,&"b_work_3")==State.HandAction.PLATE_SWAP,"canonical blank swap")
	s.interact(2,&"b_work_3")
	check(s.held_item(2)==State.Item.FISH_PLATE and s.slots[&"b_work_3"].item==State.Item.PLATE,"completed dish and blank preserved")
	check(s.can_use(1,&"b_work_3"),"rival can take shared blank plate")
	print("ARENA2 plate clear failures ",failures)
	room.get_parent().free()
	quit(int(failures>0))
