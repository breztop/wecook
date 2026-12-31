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
	check(host.actor_ids == [1,2] and host.stations.size()==32,"One shared two-seat map")
	for id in host.stations:
		if String(id).begins_with("a_"):
			var other:=StringName("b_"+String(id).substr(2))
			var a:=host.stations[id].position
			var b:=host.stations[other].position
			check(is_equal_approx(a.x,-b.x) and is_equal_approx(a.z,b.z),"Mirrored fixture "+String(id))
	check(s.orders.size()==1,"Initial order released")
	for obstacle in host.obstacles:
		check(obstacle.collision_layer==0 and not obstacle.visible,"pooled obstacle begins inactive")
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
	# Cross-service scores the destination, not the chef; unmatched tickets never consume food.
	s.interact(1,&"b_hatch")
	check(s.team_stats(1)[0]==0 and s.team_stats(2)[0]==100 and s.held_item(1)==State.Item.EMPTY,"A serving B grants only B points")
	check(not s.can_use(2,&"b_hatch") and s.held_item(2)==State.Item.FISH_PLATE,"B hatch has no matching ticket; dish retained")
	s.interact(2,&"a_hatch")
	check(s.team_stats(1)==s.team_stats(2) and s.team_stats(1)[0]==100 and s.held_item(2)==State.Item.EMPTY,"B serving A grants only A points")
	s.select_team(1)
	check(s.can_use(1,&"b_fish") and s.can_use(2,&"a_fish"),"Both chefs can use either ingredient cabinet")
	s.interact(1,&"b_fish")
	s.interact(1,&"b_prep")
	var cross_work: Dictionary[int,StringName]={2:&"b_prep"}
	s.advance(s.rules.chop_time+.01,cross_work)
	check(s.slots[&"b_prep"].item==State.Item.CUT_FISH,"B can finish A's prep on shared board")
	s.interact(1,&"b_prep")
	s.interact(1,&"b_work_1")
	s.interact(2,&"b_work_1")
	check(s.held_item(2)==State.Item.CUT_FISH and s.held_item(1)==State.Item.EMPTY,"A stages food and B takes it")
	s.interact(2,&"b_bin")
	check(s.held_item(2)==State.Item.EMPTY,"shared food discard")
	host.cooks[1].position=Vector3(-3,0,2.6)
	for i in range(120):
		await physics_frame
		host.drive_actor(1,Vector2.RIGHT,1.0/Engine.physics_ticks_per_second)
		if host.cooks[1].position.x>2.4:
			break
	check(host.cooks[1].position.x>2.4,"Physical player crosses the open promenade")
	# Factories charge on the simulation clock, stock caps at one.
	check(s.slots[&"a_factory"].timer>0,"factory initially charging")
	host.advance_work(31.0,{})
	check(s.slots[&"a_factory"].timer==0 and s.slots[&"b_factory"].timer==0,"both factories produce after 30 seconds")
	host.cooks[1].position=host.stations[&"b_factory"].position+Vector3(0,0,1.1)
	check(host.try_interact_result(1,&"b_factory")==Shared.UseResult.APPLIED and s.carrying(1),"first player takes rival factory obstacle")
	check(s.slots[&"b_factory"].timer==30 and s.held_item(1)==State.Item.EMPTY,"stock restarts without edible inventory")
	check(not s.can_use(1,&"a_fish") and not s.can_use(1,&"b_factory"),"carrying excludes food and another crate")
	host.cooks[1].position=Vector3(8.26,0,1.18)
	host.cooks[1].face(Vector3.RIGHT)
	host.cooks[2].position=Vector3(9.44,0,1.18)
	await physics_frame
	check(host.placement_cell(1)==null,"actual occupied destination invalid")
	host.cooks[2].position=Vector3(12.98,0,2.36)
	await physics_frame
	var cell:Variant=host.placement_cell(1)
	check(cell!=null,"free rival kitchen placement")
	check(host.try_interact_result(1,&"placement_1")==Shared.UseResult.APPLIED,"host places on rival floor")
	check(s.lifetimes[0]>29 and not s.carrying(1),"placement begins lifetime and frees hand")
	await physics_frame
	var pad:=host.obstacles[0].position
	check(not pad_clear(host,pad) and host.obstacles[0].collision_layer==1,"active crate blocks real capsule")
	var collider:=host.obstacles[0].get_node("Collision").shape as BoxShape3D
	check(collider.size==Shared.CRATE_SIZE and is_equal_approx(host.obstacles[0].rotation.y,0.0),"larger one-cell crate aligns to actual grid")
	var extension:=s.barrier_snapshot()
	check(guest.duel_state().valid_barrier_snapshot(extension),"bounded barrier snapshot valid")
	guest.duel_state().apply_barrier_snapshot(extension)
	guest.refresh_world()
	check(guest.obstacles[0].position==pad and guest.obstacles[0].collision_layer==1,"replica same obstacle collision")
	host.cooks[2].position=pad+Vector3(0,0,1.1)
	check(host.try_interact_result(2,&"barrier_0")==Shared.UseResult.HOLD,"defender starts clear hold")
	var holds:Dictionary[int,StringName]={2:&"barrier_0"}
	host.advance_work(1.0,holds)
	var progress:=s.slots[&"barrier_0"].timer
	check(progress>.9 and progress<1.1,"hold advances actual clear meter")
	host.advance_work(.5,{})
	check(is_equal_approx(progress,s.slots[&"barrier_0"].timer),"release stops clear progress")
	host.advance_work(2.1,holds)
	check(s.lifetimes[0]==0 and not host.obstacles[0].visible,"three seconds held clear obstacle")
	host.advance_work(31.0,{})
	host.cooks[2].position=host.stations[&"b_factory"].position+Vector3(0,0,1.1)
	check(host.try_interact_result(2,&"b_factory")==Shared.UseResult.APPLIED and s.carrying(2),"second player collects")
	host.cooks[2].position=Vector3(8.26,0,1.18)
	host.cooks[2].face(Vector3.RIGHT)
	host.cooks[1].position=Vector3(-8.26,0,2.36)
	await physics_frame
	check(host.try_interact_result(2,&"placement_2")==Shared.UseResult.APPLIED,"second player places in own kitchen")
	host.advance_work(29.0,{})
	check(s.lifetimes[0]>0,"obstacle persists to 29 seconds")
	host.advance_work(1.1,{})
	check(s.lifetimes[0]==0 and not host.obstacles[0].visible,"expires in 30 seconds")
	await physics_frame
	check(pad_clear(host,pad),"expired crate restores physical floor")
	# Both players issue a placement in the same physics tick at one tile.
	# Only the first can claim it; the second still has the original crate.
	for actor in [1,2]:
		var id:=s.FACTORIES[actor-1]
		host.cooks[actor].position=host.stations[id].position+Vector3(0,0,1.1)
		check(host.try_interact_result(actor,id)==Shared.UseResult.APPLIED,"factory stock ready and one crate per actor")
	host.cooks[1].position=Vector3(8.26,0,1.18)
	host.cooks[1].face(Vector3.RIGHT)
	host.cooks[2].position=Vector3(10.62,0,1.18)
	host.cooks[2].face(Vector3.LEFT)
	await physics_frame
	check(host.try_interact_result(1,&"placement_1")==Shared.UseResult.APPLIED,"first same-frame claim")
	check(host.try_interact_result(2,&"placement_2")!=Shared.UseResult.APPLIED and s.carrying(2),"second same-frame claim rejects and retains crate")
	host.cooks[1].position=host.obstacles[0].position+Vector3(0,0,1.1)
	var clear_hold:Dictionary[int,StringName]={1:&"barrier_0"}
	host.advance_work(3.1,clear_hold)
	check(clear_hold.is_empty() and s.lifetimes[0]==0,"placer clears own crate and old pooled hold expires immediately")
	host.cooks[2].position=Vector3(8.26,0,1.18)
	host.cooks[2].face(Vector3.RIGHT)
	host.cooks[1].position=Vector3(-8.26,0,2.36)
	await physics_frame
	check(host.try_interact_result(2,&"placement_2")==Shared.UseResult.APPLIED,"retained crate can be placed after clear")
	host.advance_work(30.1,{})
	check(s.lifetimes[0]==0,"second placement naturally expires")
	# Worst ordinary loose-food population and all four dynamic positions.
	# The real KitchenSync codec plus actual mode trailer must fit one datagram.
	var sync:=Replica.new(host)
	var pass_type:=preload("res://kitchen/rules/food_pass.gd")
	for i in pass_type.LIMIT:
		var parcel:=pass_type.Parcel.new()
		parcel.owner=1 if i%2==0 else 2
		parcel.item=State.Item.FISH if i%3==0 else State.Item.CUT_SHRIMP
		parcel.age=float(i*29%450)/1000
		parcel.origin=Vector3(3.141+i*.23,.99,1.712-i*.19)
		parcel.target=Vector3(9.883-i*.31,0,-3.842+i*.27)
		host.flight.food.parcels[i+1]=parcel
	for i in 4:
		s.positions[i]=Vector2i(3+i,1)
		s.lifetimes[i]=float(28000-i*211)/1000
		s.slots[s.BARRIERS[i]].timer=float(211+i*413)/1000
	var packet:=sync.snapshot(1,1)
	packet.append_array(PackedInt32Array([215,2,0,31000,1,40000,-1,0,-1,0]).to_byte_array())
	packet.append_array(s.barrier_snapshot().to_byte_array())
	print("ARENA2 maximum-loaded packet bytes ",packet.size()," / 1200")
	check(packet.size()<=1200,"full four barriers and loose-food snapshot stays bounded")
	var duplicate:=s.barrier_snapshot()
	duplicate[5]=duplicate[2];duplicate[6]=duplicate[3]
	check(not s.valid_barrier_snapshot(duplicate),"duplicate active barrier position rejected")
	host.flight.food.parcels.clear()
	for i in 4:s.lifetimes[i]=0
	s.hands[1]=State.Item.FISH
	host.cooks[1].position=Vector3(-2.2,0,2.6)
	var path:=host.flight.aim_path(1,Vector2.RIGHT)
	check(path.valid and path.target.x>0,"Cross-region throw permitted")
	check(host.flight.launch(1,Vector2.RIGHT),"Actual shared throw launches")
	var thrown_id:=host.flight.food.serial
	if not host.flight.food.parcels.has(thrown_id):quit(1);return
	var parcel=host.flight.food.parcels[thrown_id]
	s.carried|=2
	check(not host.flight.food.collect(s,2,thrown_id),"crate carrier cannot catch a second held object")
	s.carried&=~2
	host.cooks[2].position=Vector3(parcel.target.x,0,parcel.target.z)
	host.flight.advance(.6,{})
	if host.flight.food.parcels.has(thrown_id):
		check(host.flight.pick(2,thrown_id),"B can pick A's landed food")
	check(s.held_item(2)==State.Item.FISH,"B receives A's thrown food")
	s.hands[2]=State.Item.EMPTY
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
	# Actual local split-screen controls, both physical keyboard seat actions.
	local.set_physics_process(false)
	local.phase=local.Phase.PLAYING
	local._set_blocked(false)
	var field:Shared=local.shared_world
	field.start_shift(true)
	field.advance_work(30.1,{})
	local.round_data.ticks=roundi(field.state.elapsed*Engine.physics_ticks_per_second)
	local.set_physics_process(true)
	for actor in [1,2]:
		var id:=field.DuelState.FACTORIES[actor-1]
		field.cooks[actor].position=field.stations[id].position+Vector3(0,0,1.1)
		field.cooks[actor].face(Vector3.FORWARD)
	await physics_frame
	Input.action_press("use_station")
	Input.action_press("use_station_p2")
	await create_timer(.15).timeout
	Input.action_release("use_station")
	Input.action_release("use_station_p2")
	check(field.duel_state().carried==3,"both real local seat Use actions pick up crate")
	field.cooks[1].position=Vector3(8.26,0,1.18)
	field.cooks[1].face(Vector3.RIGHT)
	field.cooks[2].position=Vector3(-8.26,0,1.18)
	field.cooks[2].face(Vector3.LEFT)
	await physics_frame
	Input.action_press("use_station")
	Input.action_press("use_station_p2")
	await create_timer(.15).timeout
	Input.action_release("use_station")
	Input.action_release("use_station_p2")
	check(field.duel_state().carried==0 and field.duel_state().lifetimes[0]>0 and field.duel_state().lifetimes[1]>0,"two local real Use actions place on rival floors")
	field.cooks[1].position=field.obstacles[1].position+Vector3(0,0,1.1)
	field.cooks[1].face(Vector3.FORWARD)
	field.cooks[2].position=field.obstacles[0].position+Vector3(0,0,1.1)
	field.cooks[2].face(Vector3.FORWARD)
	await physics_frame
	Input.action_press("use_station")
	Input.action_press("use_station_p2")
	await create_timer(3.25).timeout
	Input.action_release("use_station")
	Input.action_release("use_station_p2")
	check(field.duel_state().lifetimes[0]==0 and field.duel_state().lifetimes[1]==0,"both actual local seat holds clear rival obstacles")
	local.queue_free()
	await process_frame
	print("Shared arena failures: ",failures)
	quit(int(failures!=0))
