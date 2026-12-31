extends "res://tests/shared_duel_flow.gd"
## Inventory priority under real obstacles: carrying is exclusive, owned food stays usable.
func _run()->void:
	var room:=_world()
	await physics_frame
	var s:=room.duel_state()
	room.advance_work(30.1,{})
	for actor in [1,2]:
		var prefix:="a_" if actor==1 else "b_"
		var other:int=3-actor
		var id:=StringName(prefix+"factory")
		room.cooks[actor].position=room.stations[id].position+Vector3(0,0,1.1)
		s.interact(actor,StringName(prefix+"fish"))
		check(room.try_interact_result(actor,id)==Shared.UseResult.REJECTED,"food hand prevents crate pickup")
		s.interact(actor,StringName(prefix+"bin"))
		check(room.try_interact_result(actor,id)==Shared.UseResult.APPLIED,"empty hand permits factory")
		check(not s.can_use(actor,StringName(prefix+"fish")),"carried crate prevents food pickup")
		check(not room.flight.launch(actor,Vector2.RIGHT),"crate not edible throwable")
		var sign_x:= -1.0 if actor==1 else 1.0
		room.cooks[actor].position=Vector3(sign_x*8.26,0,1.18)
		room.cooks[actor].face(Vector3(sign_x,0,0))
		room.cooks[other].position=Vector3(sign_x*9.44,0,1.18)
		await physics_frame
		check(room.placement_cell(actor)==null,"placement target rejects real other chef")
		room.cooks[other].position=Vector3(sign_x*12.98,0,2.36)
		await physics_frame
		check(room.try_interact_result(actor,s.PLACEMENTS[actor-1])==Shared.UseResult.APPLIED,"own floor placement frees hand")
		s.interact(other,StringName(("a_" if other==1 else "b_")+"fish"))
		room.cooks[other].position=room.obstacles[0].position+Vector3(0,0,1.1)
		check(room.try_interact_result(other,&"barrier_0")==Shared.UseResult.REJECTED,"food in hand prevents clearing")
		s.interact(other,StringName(("a_" if other==1 else "b_")+"bin"))
		check(room.try_interact_result(other,&"barrier_0")==Shared.UseResult.HOLD,"either actor can clear")
		var hold:Dictionary[int,StringName]={other:&"barrier_0"}
		room.advance_work(3.1,hold)
		check(s.lifetimes[0]==0,"opponent clears actual obstacle")
		room.advance_work(30.1,{})
	print("ARENA2 priority failures ",failures)
	room.get_parent().free()
	quit(int(failures>0))
