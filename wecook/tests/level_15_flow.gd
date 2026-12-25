extends SceneTree
const Kitchen:=preload("res://kitchen/world/kitchen.gd")
const Sync:=preload("res://network/kitchen_sync.gd")
const Item:=Kitchen.State.Item
const Pass:=preload("res://kitchen/rules/food_pass.gd")
const STEP:=0.25
var room:Kitchen
var errors:=0
var checks:=0
var ticks:=0
var bank_paths:Dictionary={}
func _initialize()->void:call_deferred("_run")
func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:errors+=1;push_error(title)
func tick(actor:int,axis:Vector2)->void:
	room.drive_actor(actor,axis,1.0/60.0)
	room.advance_work(1.0/60.0,{})
	ticks+=1
	await physics_frame
func static_clear(point:Vector3,side:int)->bool:
	if point.x*side<1.95:return false
	var deck=room.motion.support(point)
	if deck==null or deck==room.motion.shuttle:return false
	for wall in room.motion.DIVIDERS:
		var d:Vector3=(point-wall).abs()
		if maxf(d.x,d.z)<.91:return false
	for station in room.stations.values():
		if station.horizontal_offset(point).length()<.32:return false
	return true
func grid_for(side:int)->AStarGrid2D:
	if bank_paths.has(side):return bank_paths[side]
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-36,-18,73,37)
	grid.cell_size=Vector2(STEP,STEP)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-36,37):
		for z in range(-18,19):
			if not static_clear(Vector3(x*STEP,0,z*STEP),side):grid.set_point_solid(Vector2i(x,z))
	bank_paths[side]=grid
	return grid
func nearby_id(grid:AStarGrid2D,point:Vector3)->Vector2i:
	var base:=Vector2i(roundi(point.x/STEP),roundi(point.z/STEP))
	var best:=Vector2i(-99,-99);var distance:=INF
	for x in range(-2,3):
		for z in range(-2,3):
			var id:=base+Vector2i(x,z)
			if not grid.region.has_point(id) or grid.is_point_solid(id):continue
			var d:=Vector2(id.x*STEP-point.x,id.y*STEP-point.z).length()
			if d<distance:best=id;distance=d
	return best
func smooth_clear(a:Vector3,b:Vector3,side:int)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/.1))
	for i in range(n+1):
		if not static_clear(a.lerp(b,float(i)/n),side):return false
	return true
func walk(actor:int,x:float,z:float,dash:=false)->bool:
	var cook:=room.cooks[actor];var target:=Vector3(x,0,z)
	for i in 460:
		if room.fallen(actor):return false
		var diff:=target-cook.position;diff.y=0
		if diff.length()<.10 and cook.dash_left<=0:
			cook.velocity=Vector3.ZERO;return true
		var axis:=Vector2(diff.x,diff.z).normalized()
		if dash and diff.length()>1.9 and cook.cooldown<=0.0001:
			room.try_dash(actor,axis)
		await tick(actor,axis*minf(1,diff.length()*6.2))
	check(false,"Walk %s failed at %s elapsed %.2f"%[target,cook.position,room.state.elapsed]);return false
func bank_walk(actor:int,target:Vector3,side:int)->bool:
	var now:=room.cooks[actor].position
	if smooth_clear(now,target,side):return await walk(actor,target.x,target.z,true)
	var grid:=grid_for(side)
	var a:=nearby_id(grid,now);var b:=nearby_id(grid,target)
	if a.x==-99 or b.x==-99:
		check(false,"Could not plan safe bank route "+str(now)+" -> "+str(target));return false
	var path:=grid.get_id_path(a,b)
	if path.is_empty():
		check(false,"No safe route "+str(now)+" -> "+str(target));return false
	var pts:Array[Vector3]=[]
	for id in path:pts.append(Vector3(id.x*STEP,0,id.y*STEP))
	pts.append(target)
	var i:=0
	while i<pts.size():
		var far:=i
		for j in range(i+1,pts.size()):
			if smooth_clear(room.cooks[actor].position,pts[j],side):far=j
			else:break
		if not await walk(actor,pts[far].x,pts[far].z,true):return false
		i=far+1
	return true
func wait_dock(dock:int)->bool:
	var shuttle=room.motion.shuttle
	for i in 400:
		var info:Dictionary=shuttle.timeline(room.state.elapsed)
		if info.stopped and int(info.dock)==dock and float(info.remaining)>1.65:return true
		room.advance_work(.1,{})
		await physics_frame
	check(false,"No dock in time");return false
func go(actor:int,side:int,dock:int,target:Vector3)->bool:
	var cook:=room.cooks[actor]
	var current_side:int=-1 if cook.position.x<0 else 1
	if current_side!=side:
		var row:float=-2.95 if dock==0 else 2.95
		if not await bank_walk(actor,Vector3(current_side*2.22,0,row),current_side):return false
		if not await wait_dock(dock):return false
		if not await walk(actor,side*2.22,row,true):return false
	return await bank_walk(actor,target,side)
func use(actor:int,key:StringName,side:int,dock:int)->bool:
	var st:=room.stations[key]
	var opts:Array[Vector3]=[]
	for delta in [Vector3(0,0,-1.03),Vector3(0,0,1.03),Vector3(-1.03,0,0),Vector3(1.03,0,0)]:
		var at:Vector3=st.position+delta
		if (at.z>.59 if dock==1 else at.z<-.59) and static_clear(at,side):opts.append(at)
	if opts.is_empty():
		check(false,"No usable physical approach "+str(key));return false
	var cook:=room.cooks[actor]
	opts.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(cook.position)<b.distance_squared_to(cook.position))
	if not await go(actor,side,dock,opts[0]):return false
	var ok:=room.state.can_use(actor,key) and room.try_interact(actor,key)
	check(ok,"Actual use "+str(key)+" held "+str(room.state.held_item(actor))+" slot "+str(room.state.slots[key].item));return ok
func hold(actor:int,key:StringName,duration:float)->void:
	var h:Dictionary[int,StringName]={actor:key}
	room.advance_work(duration+.02,h)
	await physics_frame
func shift_clock(t:float)->void:
	room.state.elapsed=t;room.motion.seek(t)
	await physics_frame
func _run()->void:
	room=load("res://levels/level_15/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	# Co-op has no route around either end of the divider. The same scene
	# still exposes both optional bypasses in solo, including real colliders.
	for side in [-1,1]:
		var walk_deck:=room.motion.get_node("WestWalk" if side<0 else "EastWalk")
		var rim:=room.motion.get_node("WestRim" if side<0 else "EastRim")
		check(walk_deck.solo_only and not walk_deck.visible and walk_deck.get_node("Floor").collision_layer==0
			and rim.visible and rim.get_node("Barrier").collision_layer==1,
			"Co-op swaps walkable side deck for solid decor %s"%side)
		for z in [-3.0,0.0,3.0]:
			check(room.motion.support(Vector3(side*8.26,0,z))==null,"No co-op side landing at %s / %s"%[side,z])
		var player:=room.cooks[1]
		player.position=Vector3(side*7.20,0,2.75)
		player.velocity=Vector3.ZERO
		for i in 24:await tick(1,Vector2(side,0))
		check(not room.fallen(1) and absf(player.position.x)<7.67,"Solid rim blocks lateral walk before unsupported edge")
	room.start_shift(false);room.set_physics_process(false)
	await physics_frame
	for side in [-1,1]:
		var walk_deck:=room.motion.get_node("WestWalk" if side<0 else "EastWalk")
		var rim:=room.motion.get_node("WestRim" if side<0 else "EastRim")
		check(walk_deck.visible and walk_deck.get_node("Floor").collision_layer==1
			and not rim.visible and rim.get_node("Barrier").collision_layer==0,
			"Solo restores side deck and removes all rim blockers %s"%side)
		room.cooks[1].position=Vector3(side*8.26,0,-1.20)
		room.cooks[1].velocity=Vector3.ZERO
		await physics_frame
		check(await walk(1,side*8.26,1.20),"Solo physically crosses the divider end %s"%side)
	room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	bank_paths.clear()
	var shuttle=room.motion.shuttle
	check(shuttle.dwell.size()==96 and shuttle.dwell.min()>=8 and shuttle.dwell.max()<=15 and shuttle.dwell.min()!=shuttle.dwell.max(),"Variable 8–15 second random dwell sequence")
	check(room.state.rules.allow_falls and absf(shuttle.extent.x*2-3.54)<.01 and Pass.RANGE==4.5,"3.54m gap with unchanged 4.5m throw range and fall rules")
	var time:=0.0
	for i in 12:
		var at:Dictionary=shuttle.timeline(time+.01)
		var travel_at:Dictionary=shuttle.timeline(time+shuttle.dwell[i]+1.5)
		check(at.stopped and int(at.dock)==i%2 and at.span==shuttle.dwell[i] and not travel_at.stopped,"Alternating random stop then 3 second transition")
		var departure:Dictionary=shuttle.timeline(time+shuttle.dwell[i]+.75)
		var arrival:Dictionary=shuttle.timeline(time+shuttle.dwell[i]+2.25)
		check(departure.leg=="departure" and arrival.leg=="arrival" and (float(departure.offset)<0)==(i%2==0) and (float(arrival.offset)>1)==(i%2==0),"Cart physically departs own outer mouth and approaches opposite mouth")
		time+=shuttle.dwell[i]+3
	# Dock signals contain no countdown text. Their red pulse follows only
	# the last 3 seconds of a stopped cart and never continues into travel.
	check(shuttle.tracks.find_children("*","Label3D",true,false).is_empty()
		and shuttle.lamps.size()==4,"Four physical signal lamps and no dock countdown labels")
	var stop_start:=0.0
	for i in 2:
		var dock:=i%2
		var depart:float=stop_start+shuttle.dwell[i]
		var begin:=depart-3.0
		for sample in [
			[begin-.01,false,false], [begin,true,true], [begin+.25,true,false],
			[begin+.50,true,true], [depart-.49,true,true], [depart-.01,true,false],
			[depart,false,false], [depart+.11,false,false],
		]:
			var t:float=sample[0]
			var phase:Dictionary=shuttle.timeline(t)
			shuttle.seek(t)
			var red_open:=0
			var red_closed:=0
			for entry in shuttle.lamps:
				var light:=entry.light as OmniLight3D
				var mat:=entry.lamp.material_override as StandardMaterial3D
				if light.light_energy>0 and mat.emission_enabled and mat.albedo_color==shuttle.SIGNAL_RED:
					if entry.dock==dock:red_open+=1
					else:red_closed+=1
			check(shuttle.warning_active(phase)==sample[1] and shuttle.warning_lit(phase)==sample[2]
				and red_open==(2 if sample[2] else 0) and red_closed==0,
				"3s departure warning, dock %s / t %.3f (no red pulse on opposite bank)"%[dock,t])
		stop_start=depart+shuttle.TRAVEL_SECONDS
	shuttle.seek(0)

	check(room.stations[&"dough"].position.x<0 and room.stations[&"dough"].position.z<0 and room.stations[&"prep"].position.x<0 and room.stations[&"prep"].position.z>0 and room.stations[&"oven"].position.x>0 and room.stations[&"oven"].position.z<0 and room.stations[&"hatch"].position.z>0,"Four functional quadrants")
	check(room.motion.DIVIDERS.size()==6 and room.stations[&"work_9"].position.z==0 and room.stations[&"work_10"].position.z==0 and room.stations[&"work_16"].position.z==0 and room.stations[&"work_17"].position.z==0,"Original row remains complete: two interactive handoff tables on each side")
	var cook:=room.cooks[1];cook.position=Vector3(-3.54,0,-1.30);cook.velocity=Vector3.ZERO
	for i in 40:await tick(1,Vector2.DOWN)
	check(cook.position.z<-.59,"Solid divider prevents walking through counter")
	# Departure is a true void for the host, which enters normal fall/respawn.
	await shift_clock(shuttle.dwell[0]-.025)
	cook.position=Vector3(0,0,-2.95);cook.velocity=Vector3.ZERO
	room.state.hands[1]=Item.DOUGH
	for i in 5:await tick(1,Vector2.ZERO)
	check(room.fallen(1) and room.state.held_item(1)==Item.EMPTY and room.motion.support(Vector3(0,0,-2.95))==null,"Departure kills rider and loses held raw ingredient")
	var falling_sync:=Sync.new(room);var falling_packet:=falling_sync.snapshot(1,1)
	var falling_replica=load("res://levels/level_15/kitchen.tscn").instantiate()
	root.add_child(falling_replica);falling_replica.start_shift(true);falling_replica.set_physics_process(false)
	var falling_copy:=Sync.new(falling_replica)
	check(falling_copy.apply(falling_packet,1,0)==1 and falling_replica.fallen(1) and falling_replica.state.held_item(1)==Item.EMPTY,"Departure recovery and loss replicate unchanged")
	falling_replica.free()
	room.advance_work(room.state.rules.respawn_seconds+.05,{})
	await physics_frame
	check(not room.fallen(1) and room.motion.support(cook.position)!=null,"Normal respawn restores chef to lawful floor")
	var transit:float=shuttle.dwell[0]+1.0
	await shift_clock(transit)
	check(shuttle.get_node("Floor").collision_layer==0 and room.motion.support(shuttle.position)==null,"Moving visual wagon has no collision/support")
	cook.position=Vector3(-2.12,0,-1.45);cook.velocity=Vector3.ZERO
	for i in 20:await tick(1,Vector2.RIGHT)
	check(room.fallen(1),"Stepping off a bank into a moving-cart gap kills, not clamps")
	room.advance_work(room.state.rules.respawn_seconds+.05,{})
	await physics_frame
	await shift_clock(shuttle.dwell[0]+1.5)
	# Direct legal receiving-bank throw, without boarding a cart or extending range.
	cook.position=Vector3(-2.05,0,2.95);cook.velocity=Vector3.ZERO
	room.cooks[2].position=Vector3(2.45,0,2.95)
	room.state.hands[1]=Item.TOMATO
	check(room.flight.launch(1,Vector2.RIGHT),"Actual throw raw ingredient across 3.54m gap")
	room.advance_work(Pass.TIME+.01,{})
	await physics_frame
	check(room.state.held_item(2)==Item.TOMATO or room.flight.food.parcels.size()>0,"Ingredient arrived or was caught on opposite legal bank")
	if room.flight.food.parcels.size()>0:
		for parcel in room.flight.food.parcels.values():
			check(parcel.target.x>1.77 and room.motion.support(parcel.target)!=null,"Landed on legitimate receiving bank, not a void")
	room.start_shift(true);room.set_physics_process(false);room.advance_work(transit,{})
	var sync:=Sync.new(room);var packet:=sync.snapshot(1,1)
	var replica=load("res://levels/level_15/kitchen.tscn").instantiate();root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false)
	var copy:=Sync.new(replica)
	check(copy.apply(packet,1,0)==1 and replica.motion.shuttle.position.distance_to(shuttle.position)<.002 and replica.motion.shuttle.dwell==shuttle.dwell and replica.motion.support(replica.motion.shuttle.position)==null,"Same-version replica restores exact phase and disabled moving support")
	replica.free()
	if OS.get_cmdline_user_args().has("--critical"):
		room.free();print("level15 critical: ",checks," checks, ",errors," failures");quit(int(errors>0));return
	# Normal non-practice solo run. Every action below is physical drive,
	# normal station interaction, held work, or an ordinary dock/bake wait.
	room.start_shift(false,false);room.set_physics_process(false)
	await physics_frame
	var ok:=true
	for n in 6:
		if not ok or room.state.elapsed>=room.state.rules.duration:break
		# Batch two raw ingredients onto the divider, carry the third
		# around the outside and assemble from the prep side.
		ok=await use(1,&"dough",-1,0)
		if ok:ok=await use(1,&"work_9",-1,0)
		if ok:ok=await use(1,&"tomato",-1,0)
		if ok:ok=await use(1,&"work_10",-1,0)
		if ok:ok=await use(1,&"cheese",-1,0)
		if ok:ok=await use(1,&"prep",-1,1)
		if ok:await hold(1,&"prep",room.state.rules.chop_time);ok=await use(1,&"prep",-1,1)
		if ok:ok=await use(1,&"work_14",-1,1)
		for key in [&"work_9",&"work_10"]:
			if ok:ok=await use(1,key,-1,1)
			if ok:ok=await use(1,&"prep",-1,1)
			if ok:await hold(1,&"prep",room.state.rules.chop_time);ok=await use(1,&"prep",-1,1)
			if ok:ok=await use(1,&"work_14",-1,1)
		if ok:ok=await use(1,&"work_14",-1,1)
		if ok:ok=await use(1,&"work_16",1,1)
		if ok:ok=await use(1,&"plates" if room.state.drained_plates==0 else &"drain",1,1)
		if ok:ok=await use(1,&"work_17",1,1)
		if ok:ok=await use(1,&"work_16",1,0)
		if ok:ok=await use(1,&"oven",1,0)
		if ok:ok=await use(1,&"work_17",1,0)
		if ok:
			room.advance_work(maxf(0,room.state.rules.bake_time-room.state.slots[&"oven"].timer+.03),{})
			ok=await use(1,&"oven",1,0)
		if ok:ok=await use(1,&"work_16",1,0)
		if ok:ok=await use(1,&"oven",1,0)
		if ok:ok=await use(1,&"work_17",1,0)
		if ok:ok=await use(1,&"work_16",1,1)
		if ok:ok=await use(1,&"hatch",1,1)
		print("Physical solo order ",n+1,": served ",room.state.served,", score ",room.state.score,", elapsed ",room.state.elapsed)
		if ok and n<5:
			ok=await use(1,&"returns",1,1)
			if ok:ok=await use(1,&"sink",1,1)
			if ok:await hold(1,&"sink",room.state.rules.wash_time)
			if ok:ok=await use(1,&"work_17",1,1)
			if ok:ok=await use(1,&"work_14",-1,1)
	check(ok and room.state.served>=room.state.rules.minimum_deliveries and room.state.stars()>0,"Physical solo minimum deliveries within original 487s and score threshold")
	print("level15 actual solo: ",room.state.served," served, ",room.state.score," points, ",room.state.elapsed,"s, ",ticks," physical movement ticks, stars ",room.state.stars())
	# Allow the normal ticket expirations and end-of-shift rules to settle.
	room.advance_work(room.state.rules.duration-room.state.elapsed+.02,{})
	check(room.state.phase==Kitchen.State.Phase.FINISHED and room.state.served>=room.state.rules.minimum_deliveries and room.state.stars()>=1,"Scored shift is actually finished at the original deadline")
	print("level15 final score ",room.state.score,", final stars ",room.state.stars(),", deadline ",room.state.elapsed)
	room.free();print("level15 mine shuttle: ",checks," checks, ",errors," failures");quit(int(errors>0))
