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


func pad_clear(host:Shared,point:Vector3)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.29
	capsule.height=1.13
	q.shape=capsule
	q.collision_mask=1
	q.transform=Transform3D(Basis.IDENTITY,point+Vector3(0,.59,0))
	return host.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()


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
	for obstacle in host.obstacles:
		check(pad_clear(host,obstacle.position),"open pad is traversable on either side")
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
	host.refresh_world()
	check(host.markers[1].text.ends_with(tr("Area busy")) and host.obstacle_blocker(2)==1,"real occupied pad is not ready")
	check(not s.can_use(1,&"b_switch") and s.action_hint(1,&"b_switch")=="A player is in the obstacle area","world-aware shared hand plan rejects real cook occupancy")
	s.interact(1,&"b_switch")
	check(s.slots[&"b_switch"].timer==0,"direct state action also refuses real occupied pad")
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"Cannot spawn obstacle onto another player")
	var origin:=host.obstacles[1].position
	host.cooks[2].position=origin+Vector3(.75,0,.75)
	check(host.obstacle_blocker(2)==1 and host.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"rounded corner overlap rejected")
	# Real ingredient launch ending on the open pad: prevent a crate
	# from appearing over a parcel even if the cook has moved away.
	s.interact(2,&"b_fish")
	var launched:=false
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var from:Vector3=origin-Vector3(dir.x,0,dir.y)*4.5
		if not pad_clear(host,from):continue
		host.cooks[2].position=from
		var parcel=host.flight.aim_path(2,dir)
		if parcel.valid and parcel.station==&"" and parcel.target.distance_to(origin)<.05:
			launched=host.flight.launch(2,dir)
			break
	check(launched,"real throw aimed at pad")
	if launched:
		for i in 30:host.advance_work(1.0/60,{})
		host.refresh_world()
		check(host.obstacle_blocker(2)==2 and host.markers[1].text.ends_with(tr("Area busy")),"actual landed ingredient blocks crate spawn")
		check(not s.can_use(1,&"b_switch") and s.action_hint(1,&"b_switch")=="Clear the obstacle area first","shared hand eligibility and prompt reject actual parcel occupancy")
		s.interact(1,&"b_switch")
		check(s.slots[&"b_switch"].timer==0,"direct state action cannot spawn on actual landed food")
		check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"occupied by food rejection")
		host.cooks[2].position=origin
		check(host.flight.pick(2,host.flight.nearby(2)),"actual pickup clears parcel")
		s.interact(2,&"b_bin")
	host.cooks[2].position=origin+Vector3(.99,0,0)
	host.refresh_world()
	check(host.obstacle_blocker(2)==0 and host.markers[1].text.ends_with(tr("Ready")),"safe adjacent chef does not falsely block pad")
	check(host.try_interact_result(1,&"b_switch")==Shared.UseResult.APPLIED,"Visiting rival triggers bounded obstruction")
	host.refresh_world()
	check(host.obstacles[1].collision_layer==1 and host.obstacles[1].visible,"Physical obstacle is visible and collidable")
	await physics_frame
	var pad:=host.obstacles[1].position
	check(not pad_clear(host,pad),"active crate blocks real chef capsule")
	check(pad_clear(host,host.cooks[2].position),"safe adjacent chef does not overlap activated box")
	for offset in [-1.65,1.65]:
		check(pad_clear(host,pad+Vector3(0,0,offset)),"active crate leaves two clear bypasses")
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
	await physics_frame
	check(pad_clear(host,pad),"expired crate returns safe crossing")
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
