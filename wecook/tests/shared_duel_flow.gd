extends SceneTree

const Shared := preload("res://modes/versus_shared/shared_kitchen.gd")
const Scene := preload("res://modes/versus/levels/shared_arena/kitchen.tscn")
const Local := preload("res://modes/versus/levels/shared_arena/local_match.tscn")
const Match := preload("res://modes/versus/versus_match.gd")
const Catalog := preload("res://levels/catalog.gd")
const Replica := preload("res://network/kitchen_sync.gd")
const State := Shared.State
var failures:=0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, description: String) -> void:
	if not condition:
		failures+=1
		push_error(description)


func _world() -> Shared:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.world_3d=World3D.new()
	root.add_child(viewport)
	var kitchen:=Scene.instantiate() as Shared
	var rules:=Match.rules_for(Catalog.rules(0),300)
	rules.duo=null
	rules.plate_stock=0
	rules.auto_plates=true
	kitchen.level_rules=rules
	kitchen.networked=true
	viewport.add_child(kitchen)
	kitchen.set_physics_process(false)
	kitchen.start_shift(true)
	return kitchen


func _run() -> void:
	var host:=_world()
	var guest:=_world()
	await process_frame
	var s:=host.duel_state()
	check(host.actor_ids == [1,2] and host.stations.size()==26,"One shared two-seat map")
	for id in host.stations:
		if String(id).begins_with("a_"):
			var other:=StringName("b_"+String(id).substr(2))
			var a:=host.stations[id].position
			var b:=host.stations[other].position
			check(is_equal_approx(a.x,-b.x) and is_equal_approx(a.z,b.z),"Mirrored fixture "+String(id))
	check(s.orders.size()==1,"Initial order released")
	for team in [1,2]:
		var prefix: String = "a_" if team==1 else "b_"
		s.interact(team,StringName(prefix+"fish"))
		check(s.held_item(team)==State.Item.FISH,"Team gets its actual ingredient")
		s.interact(team,StringName(prefix+"prep"))
	var work: Dictionary[int,StringName] = {1:&"a_prep",2:&"b_prep"}
	s.advance(s.rules.chop_time+.01,work)
	for team in [1,2]:
		var prefix: String = "a_" if team==1 else "b_"
		check(s.slots[StringName(prefix+"prep")].item==State.Item.CUT_FISH,"Team actually chops sashimi")
		s.interact(team,StringName(prefix+"plates"))
		s.interact(team,StringName(prefix+"prep"))
		check(s.held_item(team)==State.Item.FISH_PLATE,"Team plates its own sashimi")
	s.interact(1,&"b_hatch")
	check(s.team_stats(1)[0]==0 and s.hands[1]==State.Item.FISH_PLATE,"Rival hatch cannot steal or credit order")
	s.interact(1,&"a_hatch")
	check(s.team_stats(1)[0]>0 and s.team_stats(2)[0]==0 and s.team_stats(2)[1]==0,"Team score and order ledger independent")
	s.select_team(2)
	check(s.orders.size()==1 and s.matching_order(State.Item.FISH_PLATE)==0,"Rival ticket remains untouched")
	s.interact(2,&"b_hatch")
	check(s.team_stats(1)==s.team_stats(2),"Same service earns exactly equal score")
	s.select_team(1)
	check(not s.can_use(1,&"b_fish") and not s.can_use(2,&"a_fish"),"Rival cannot take supplies")
	host.cooks[1].position=Vector3(-3,0,2.6)
	for i in range(120):
		await physics_frame
		host.drive_actor(1,Vector2.RIGHT,1.0/Engine.physics_ticks_per_second)
		if host.cooks[1].position.x>2.4:
			break
	check(host.cooks[1].position.x>2.4,"Physical player crosses the open promenade")
	host.cooks[1].position=host.stations[&"b_switch"].position+Vector3(0,0,1.1)
	host.cooks[2].position=host.obstacles[1].position
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"Cannot spawn obstacle onto another player")
	host.cooks[2].position=host.spawns[2].position
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.APPLIED,"Visiting rival triggers bounded obstruction")
	host.refresh_world()
	check(host.obstacles[1].collision_layer==1 and host.obstacles[1].visible,"Physical obstacle is visible and collidable")
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"Switch cannot be spammed")
	var host_replica:=Replica.new(host)
	var guest_replica:=Replica.new(guest)
	guest.flight.replica=true
	guest.duel_state().select_team(2)
	s.select_team(2)
	var packet:=host_replica.snapshot(1,1)
	s.select_team(1)
	check(guest_replica.apply(packet,1,0)==1 and guest.duel_state().blocked(2),"Authoritative obstruction timer survives snapshot")
	check(guest.obstacles[1].collision_layer==1 and guest.obstacles[1].visible,"Replica uses same obstacle collision")
	host.cooks[2].position=host.stations[&"b_switch"].position+Vector3(0,0,-1.1)
	check(host.try_interact_result(2,&"b_switch")==Shared.UseResult.APPLIED,"Defender may clear immediately")
	host.refresh_world()
	check(host.obstacles[1].collision_layer==0 and not s.blocked(2),"Clearing does not reset recharge")
	host.advance_work(16.0,{})
	check(s.slots[&"b_switch"].timer==0.0,"Cooldown expires on simulation clock")
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.APPLIED,"Recharged switch may be used again")
	host.advance_work(4.2,{})
	host.refresh_world()
	check(not s.blocked(2) and not host.obstacles[1].visible,"Obstacle self-clears in four seconds")
	s.select_team(2)
	packet=host_replica.snapshot(1,2)
	s.select_team(1)
	check(guest_replica.apply(packet,1,1)==2 and not guest.duel_state().blocked(2),"New snapshot removes obstacle")
	check(guest_replica.apply(packet,1,2)==2,"Stale snapshot cannot replace round state")
	s.hands[1]=State.Item.FISH
	host.cooks[1].position=Vector3(-2.2,0,2.6)
	check(not host.flight.aim_path(1,Vector2.RIGHT).valid,"Throws cannot contaminate rival kitchen")
	host.get_parent().queue_free()
	guest.get_parent().queue_free()
	await process_frame
	var local:=Local.instantiate()
	local.duration_seconds=600
	root.add_child(local)
	await process_frame
	check(local.kitchens.size()==2 and local.kitchens[0]==local.kitchens[1],"Local split-screen shares one kitchen instance")
	check(local.views[0].world_3d==local.views[1].world_3d,"Local screens render same physics world")
	check(local.shared_world.state.rules.duration==600.0,"Ten-minute selected duration")
	local.queue_free()
	await process_frame
	print("Shared arena failures: ",failures)
	quit(int(failures!=0))
