extends SceneTree
const K:=preload("res://kitchen/world/kitchen.gd")
const S:=K.State
const Sync:=preload("res://network/kitchen_sync.gd")
const Raft:=preload("res://levels/level_20/raft_deck.gd")
const CORNERS:=[&"raft_work_nw",&"raft_work_ne",&"raft_work_sw",&"raft_work_se"]
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,desc:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(desc)
func setup(parent:Node=root)->K:
	var kitchen:K=load("res://levels/level_20/kitchen.tscn").instantiate()
	parent.add_child(kitchen)
	kitchen.start_shift(true)
	kitchen.set_physics_process(false)
	return kitchen
func _at(room:K,actor:int,pad:int)->void:
	var raft:Raft=room.motion.raft
	var p:Vector2=Raft.PAD_CENTERS[pad] if pad>=0 else Vector2(.75 if actor==2 else -.75,.75)
	room.cooks[actor].position=raft.position+Vector3(p.x,.001,p.y)
func _step(room:K,n:int)->void:
	for i in n:
		room.drive_actor(1,Vector2.ZERO,1.0/60.0)
		room.drive_actor(2,Vector2.ZERO,1.0/60.0)
		room.advance_work(1.0/60.0,{})
func _reset(room:K)->void:
	room.start_shift(true)
	_at(room,1,-1)
	_at(room,2,-1)
func _sync(host:K,guest:K,sync:Sync,rs:Sync,seq:int):
	var d:Raft=host.motion.raft
	check(rs.apply(sync.snapshot(1,seq),1,seq-1)==seq,"authoritative snapshot accepted")
	var g:Raft=guest.motion.raft
	check(g.position.distance_to(d.position)<.002,"replica raft pose")
	check(g.velocity().distance_to(d.velocity())<.002,"replica velocity")
	for i in 4:
		check(guest.state.slots[Raft.COMMANDS[i]].working==host.state.slots[Raft.COMMANDS[i]].working,"replica pressure flag")
func _station_approaches(room:K):
	var raft:Raft=room.motion.raft
	for id in room.stations:
		if id in Raft.COMMANDS or id in CORNERS:continue
		var station=room.stations[id]
		check(room.motion.support(station.position)==null,"not standable "+str(id))
		# Align the movable raft edge to each device. The station's actual
		# interaction reach and nearest target must be accessible from the raft.
		var p:Vector3=station.position
		var center:=Vector2(clampf(p.x,-Raft.LIMIT,Raft.LIMIT),clampf(p.z,-Raft.LIMIT,Raft.LIMIT))
		raft.set_pose(center,Vector2.ZERO)
		room.motion.seek(room.state.elapsed)
		var ok:=false
		for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var point:Vector3=p+dir*1.05
			if room.motion.support(point)!=raft or not room.flight._clear(point):continue
			var cook:=room.cooks[1]
			cook.position=point
			cook.face(-dir)
			if room.target_for(cook)==id and room._can_reach(cook,id):
				ok=true
				break
		check(ok,"accessible from raft: "+str(id))
func _test_throws(room:K):
	var raft:Raft=room.motion.raft
	for id in [&"bench_2",&"bench_7",&"bench_14",&"bench_18"]:
		var station=room.stations[id]
		var p:Vector3=station.position
		var direction:=Vector2(signf(p.x),0) if absf(p.x)>absf(p.z) else Vector2(0,signf(p.z))
		var center:=Vector2(clampf(p.x,-Raft.LIMIT,Raft.LIMIT),clampf(p.z,-Raft.LIMIT,Raft.LIMIT))
		raft.set_pose(center,Vector2.ZERO)
		room.motion.seek(room.state.elapsed)
		var start:=p-Vector3(direction.x,0,direction.y)*2.0
		room.cooks[1].position=start
		room.cooks[2].position=raft.position
		room.state.hands[1]=S.Item.CUT_POTATO
		room.state.slots[id].item=S.Item.EMPTY
		var plan=room.flight.aim_path(1,direction)
		check(plan.station==id,"aim snaps to fixed table "+str(id))
		check(room.flight.launch(1,direction),"throw from moving raft")
		room.flight.advance(.6,{})
		check(room.state.slots[id].item==S.Item.CUT_POTATO,"ingredient landed on fixed counter")
		room.state.slots[id].item=S.Item.EMPTY
	# Missed raw food over water disappears through the existing flight path.
	room.flight.reset()
	raft.set_pose(Vector2.ZERO,Vector2.ZERO)
	room.motion.seek(room.state.elapsed)
	room.cooks[1].position=Vector3(-2.2,0,0)
	room.cooks[2].position=Vector3(1.5,0,1.5)
	room.state.hands[1]=S.Item.CUT_POTATO
	check(room.flight.launch(1,Vector2.LEFT),"throw into water")
	room.flight.advance(.6,{})
	check(room.flight.food.parcels.is_empty() and room.state.hands[1]==S.Item.EMPTY,"miss splashes instead of returning")

func _corner_approach(room:K,id:StringName)->bool:
	var raft:Raft=room.motion.raft
	var station=room.stations[id]
	var cook:=room.cooks[1]
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var at:Vector3=station.position+dir*1.05
		if room.motion.support(at)!=raft or not room.flight._clear(at):continue
		cook.position=at
		cook.face(-dir)
		if room.target_for(cook)==id and room._can_reach(cook,id):return true
	return false

func _corner_tables(host:K,guest:K,sync:Sync,rs:Sync):
	_reset(host)
	var raft:Raft=host.motion.raft
	var anchors:Dictionary={}
	var homes:Dictionary={}
	for id:StringName in CORNERS:
		var station=host.stations[id]
		check(station.kind==S.Kind.COUNTER and raft.riders.has(id),"canonical raft counter")
		check(host.motion.support(station.position)==raft,"table is on moving raft")
		check(_corner_approach(host,id),"corner reachable from deck interior")
		host.state.hands[1]=S.Item.CUT_POTATO
		check(host.try_interact(1,id) and host.state.slots[id].item==S.Item.CUT_POTATO and host.state.hands[1]==S.Item.EMPTY,"place ingredient on table")
		homes[id]=station.position
		anchors[id]=station.item_view.global_position
	# Actual pressure activates after half a second, with the four tables loaded.
	_at(host,1,0);_at(host,2,3)
	_step(host,90)
	var moved:Vector3=raft.position
	check(moved.x<0 and moved.z<0,"occupied tables permit diagonal motion")
	for id:StringName in CORNERS:
		check(host.stations[id].position.distance_to(homes[id]+moved)<.001,"table rides raft")
		check(host.stations[id].item_view.global_position.distance_to(anchors[id]+moved)<.001,"food anchor rides table")
		check(host.state.slots[id].item==S.Item.CUT_POTATO,"food retained while moving")
	_sync(host,guest,sync,rs,3)
	for id:StringName in CORNERS:
		check(guest.state.slots[id].item==S.Item.CUT_POTATO and guest.stations[id].position.distance_to(host.stations[id].position)<.002,"guest table contents and pose")
		# After motion, the same physical approach and ordinary use retrieves the food.
		check(_corner_approach(host,id),"corner reachable at new pose")
		host.state.hands[1]=S.Item.EMPTY
		check(host.try_interact(1,id) and host.state.hands[1]==S.Item.CUT_POTATO and host.state.slots[id].item==S.Item.EMPTY,"take ingredient back")
	# Probe every pressure pad from the centre with actual walking/clearance:
	# the nearest corner worktop cannot narrow a cardinal access path.
	_reset(host)
	for i in 4:
		var p:Vector2=Raft.PAD_CENTERS[i]
		for j in 8:
			var at:=Vector3(p.x,0,p.y)*(float(j+1)/8.0)
			check(host.flight._clear(at),"clear cardinal path")
		host.cooks[1].position=Vector3.ZERO
		host.cooks[2].position=Vector3(-p.x,0,-p.y)
		await physics_frame
		var reached:=false
		for j in 90:
			host.drive_actor(1,Raft.DIRECTIONS[i],1.0/60.0)
			var at:Vector3=host.cooks[1].position
			var diff:Vector2=(Vector2(at.x,at.z)-p).abs()
			if diff.x<Raft.PAD_HALF and diff.y<Raft.PAD_HALF:
				reached=true
				break
		check(reached,"actual player walks onto pad %d (%s)"%[i,str(host.cooks[1].position)])
		_reset(host)

func run():
	var host:=setup()
	await physics_frame
	var raft:Raft=host.motion.raft
	var sync:=Sync.new(host)
	var guest_view:=SubViewport.new()
	guest_view.own_world_3d=true
	root.add_child(guest_view)
	var guest:=setup(guest_view)
	guest.flight.replica=true
	var rs:=Sync.new(guest)
	check(host.motion.decks.size()==1,"only one walkable deck")
	check(raft.extent.is_equal_approx(Vector2(2.95,2.95)),"5x5")
	_step(host,60)
	check(raft.position.is_zero_approx(),"idle never moves")
	for i in 4:
		_reset(host)
		_at(host,1,i)
		_step(host,29)
		check(raft.velocity().is_zero_approx() and raft.position.is_zero_approx(),"under 0.5 seconds no motion")
		_step(host,1)
		check(raft.velocity().distance_to(Raft.DIRECTIONS[i]*Raft.SPEED)<.001,"pressure activates exactly after half second")
		var start:=host.cooks[1].position-raft.position
		host.state.hands[1]=S.Item.CUT_POTATO
		_step(host,60)
		check(raft.position.distance_to(Vector3(Raft.DIRECTIONS[i].x*Raft.SPEED,0,Raft.DIRECTIONS[i].y*Raft.SPEED))<.01,"travel "+str(i))
		check((host.cooks[1].position-raft.position).distance_to(start)<.01,"passenger retains deck position")
		check(host.state.hands[1]==S.Item.CUT_POTATO,"held food rides")
		_at(host,1,-1)
		_step(host,1)
		var stopped:=raft.position
		_step(host,60)
		check(raft.position.distance_to(stopped)<.001 and raft.velocity().is_zero_approx(),"release stops")
	# Opposite active pressure cancels instead of giving last actor priority.
	_reset(host)
	_at(host,1,0);_at(host,2,2)
	_step(host,120)
	check(raft.position.is_zero_approx() and raft.velocity().is_zero_approx(),"north/south cancel")
	_reset(host)
	_at(host,1,1);_at(host,2,3)
	_step(host,120)
	check(raft.position.is_zero_approx() and raft.velocity().is_zero_approx(),"east/west cancel")
	_reset(host)
	_at(host,1,0);_at(host,2,3)
	_step(host,90)
	check(raft.position.x<0 and raft.position.z<0 and is_equal_approx(raft.position.x,raft.position.z),"diagonal north west")
	check(absf(raft.velocity().length()-Raft.SPEED)<.001,"diagonal normalized")
	_sync(host,guest,sync,rs,1)
	_step(host,120)
	check(absf(raft.position.x+Raft.LIMIT)<.001 and absf(raft.position.z+Raft.LIMIT)<.001,"boundary clamps")
	check(raft.velocity().is_zero_approx(),"stopped at corner")
	_sync(host,guest,sync,rs,2)
	check(sync.use(1,sync.stations.find(Raft.COMMANDS[0]),0)==&"out_of_range","cannot manually activate pressure switch")
	# Walking beyond a side stays on deck even when the fixed fixtures are close.
	host.cooks[1].position=raft.position+Vector3(-2.8,0,0)
	for i in 75:host.drive_actor(1,Vector2.LEFT,1.0/60.0)
	check(host.motion.support(host.cooks[1].position)==raft and not host.fallen(1),"never walks off raft")
	_station_approaches(host)
	_test_throws(host)
	await _corner_tables(host,guest,sync,rs)
	_reset(host)
	check(raft.position.is_zero_approx() and raft.velocity().is_zero_approx(),"shift reset")
	print("PRESSURE RAFT ",checks," checks ",failures," failures")
	quit(int(failures>0))
