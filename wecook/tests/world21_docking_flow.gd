extends "res://tests/level17_raft_transfer_flow.gd"
const ID:=&"platform_button"
var ferry:Node3D
var upper:Node3D
var lower:Node3D

func step_walk(actor:int,dest:Vector3,seconds:float)->bool:
	for frame in ceili(seconds*60):
		var pos:Vector3=room.cooks[actor].position
		var delta:=Vector2(dest.x-pos.x,dest.z-pos.z)
		if delta.length()<.16:return true
		room.drive_actor(actor,(delta*2.8).limit_length(),1.0/60.0)
		room.advance_work(1.0/60.0,{})
		if room.fallen(actor):return false
	return false

func advance_deck(seconds:float)->void:
	for f in ceili(seconds*60):
		for actor in [1,2]:room.drive_actor(actor,Vector2.ZERO,1.0/60.0)
		room.advance_work(1.0/60.0,{})

func _run()->void:
	room=load("res://levels/level_18/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	ferry=room.motion.get_node("Platform1");upper=room.motion.get_node("Platform0");lower=room.motion.get_node("Platform2")
	check(not room.stations.has(&"plates_3") and room.stations.has(&"plates_2") and room.stations.has(&"plates"),"remove only right-bottom plate rack")
	for i in 4:
		var id:=StringName("lower_counter_%d"%i)
		check(room.stations.has(id) and room.stations[id].kind==S.Kind.COUNTER and room.motion.support(room.stations[id].position)==lower,"bottom hole filled by shared bench")
	for id in [&"rice_drop",&"wrap_drop"]:
		var stock=room.stations[id]
		check(not stock.visible and not stock.landed and stock.collision_layer==0 and is_equal_approx(stock.position.x,4.72),"right cabinet inactive at start")
		room.cooks[2].position=Vector3(3.54,.025,stock.position.z)
		check(not room._can_reach(room.cooks[2],id),"no ghost interaction")
	# Trigger the actual button on the ferry and approach while still .1m
	# short of the south pier, then cross using normal physical input.
	room.cooks[1].position=Vector3(0,.025,-1.77)
	room.cooks[2].position=Vector3(0,.025,4.13)
	check(_use(1,ID,ferry),"actual first docking command")
	room.advance_work(3.04,{})
	var gap:float=lower.area().position.y-ferry.area().end.y
	check(gap>0 and gap<room.motion.DOCK_GAP,"approaching dock has small real gap")
	var seam:Vector3=Vector3(0,0,(lower.area().position.y+ferry.area().end.y)*.5)
	check(room.motion.support(seam)!=null,"small docking gap is now supported")
	room.cooks[2].position=Vector3(0,.025,3.85)
	room.cooks[2].velocity=Vector3.ZERO
	room.cooks[1].position=ferry.position+Vector3(-.62,.025,0)
	await physics_frame
	check(await step_walk(2,Vector3(0,.025,2.1),1.5),"chef boards before full docking without falling")
	check(room.motion.support(room.cooks[2].position)==ferry,"actual passenger supported by shuttle")
	# In the middle of the river, the same seam rule will not bridge metres
	# of open water. Staging time on the actual canonical button command.
	room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	check(_use(1,ID,ferry),"start second real crossing")
	room.advance_work(1.75,{})
	check(room.motion.support(Vector3(0,0,-2.95))==null and room.motion.support(Vector3(0,0,2.95))==null,"large gaps remain fall hazards")
	# Transition snapshot and right-side falling cabinets use the same
	# room clock on both peers; actual drop tested before and after landing.
	room.start_shift(true);room.set_physics_process(false)
	room.advance_work(150.4,{})
	var rice=room.stations[&"rice_drop"]
	var wrap=room.stations[&"wrap_drop"]
	check(rice.visible and rice.position.y>2 and not rice.landed and rice.collision_layer==0 and not wrap.visible,"staggered visible falling crate")
	room.cooks[2].position=Vector3(4.72,.025,4.13)
	check(not room._can_reach(room.cooks[2],&"rice_drop"),"no midair food")
	check(absf(upper.art.rotation.z)+absf(ferry.art.position.y)>.001,"clock-based visual hull shake")
	room.advance_work(1.3,{})
	check(rice.landed and wrap.landed and rice.visible and wrap.visible,"both right cabinets landed")
	check(rice.collision_layer!=0 and wrap.collision_layer!=0 and rice.position.y==0 and wrap.position.y==0,"normal stock collision restored")
	check(room.flight._clear(room.cooks[2].position) and room.motion.support(room.cooks[2].position)==lower,"chef clear of landing collision")
	check(room.state.rules.recipes.size()==2 and room.state.rules.duration==429 and room.state.rules.minimum_deliveries==6,"original challenge remains")
	check(_use(2,&"rice_drop",lower) and room.state.held_item(2)==S.Item.RICE,"real rice picked from landed cabinet")
	check(_use(2,&"stove",lower),"real rice put into pot")
	room.advance_work(room.state.rules.boil_time+.05,{})
	check(_use(2,&"plates_2",lower) and _use(2,&"stove",lower),"real cooked rice plated")
	check(_use(2,&"wrap_drop",lower) and room.state.held_item(2)==S.Item.RICE_WRAP_DISH,"real dropped wrapper combined")
	# Keep the original burrito cooperation: lower chef plates the dropped
	# rice+wrapper, carries it over the real shuttle, upper chef adds beef.
	check(_use(1,ID,ferry),"call shuttle down for plate transport")
	advance_deck(3.6)
	room.cooks[2].position=Vector3(0,.025,3.9)
	room.cooks[1].position=ferry.position+Vector3(-1.18,.025,0)
	await physics_frame
	check(await step_walk(2,Vector3(0,.025,2.65),1.8),"plate carried onto lower dock")
	check(room.state.held_item(2)==S.Item.RICE_WRAP_DISH,"rice wrap survives boarding")
	check(await step_walk(2,Vector3(0,.025,.72),1.6),"passenger clears the switch approach")
	check(_use(1,ID,ferry),"call shuttle back up")
	advance_deck(3.6)
	check(room.motion.support(room.cooks[2].position)==ferry,"plate passenger carried to upper dock")
	check(await step_walk(2,Vector3(0,.025,-4.3),2.0),"plate carried onto upper pier")
	check(await step_walk(2,Vector3(1.7,.025,-5.0),1.4),"clear the boarding lane")
	check(_use(1,&"beef",ferry),"take canonical beef on shuttle")
	room.cooks[1].position=Vector3(0,.025,-2.5)
	await physics_frame
	check(await step_walk(1,Vector3(0,.025,-4.3),1.6),"carry beef across upper dock")
	check(_use(1,&"prep",upper),"place beef on upper board")
	room.advance_work(room.state.rules.chop_time+.05,{1:&"prep"})
	check(_use(1,&"prep",upper) and _use(1,&"pan",upper),"cut and load beef")
	room.advance_work(room.state.rules.cook_time+.05,{})
	check(_use(2,&"pan",upper) and room.state.held_item(2)==S.Item.BEEF_WRAP_DISH,"original beef burrito assembled")
	check(_use(2,&"hatch",upper) and room.state.served==1,"original dish served through actual hatch")
	var replica:K=load("res://levels/level_18/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true);replica.set_physics_process(false);replica.flight.replica=true
	var packet:=Sync.new(room).snapshot(1,1)
	check(packet.size()<=1200 and Sync.new(replica).apply(packet,1,0)==1,"existing network packet size and format")
	check(replica.stations[&"rice_drop"].landed and replica.stations[&"wrap_drop"].landed,"replica derives identical landing")
	check(replica.state.held_item(2)==room.state.held_item(2),"replica canonical food")
	replica.free()
	if "--render" in OS.get_cmdline_user_args():
		room.start_shift(true);room.set_physics_process(false)
		room.camera.current=true
		var args=OS.get_cmdline_user_args();var dir:String=args[args.find("--render")+1]
		room.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		room.camera.position=Vector3(0,23,16)
		room.camera.look_at(Vector3.ZERO);room.camera.size=20
		for stamp in [142.0,147.5,150.6,152.0]:
			room.state.elapsed=stamp;room.motion.seek(stamp);room.refresh_world()
			room.cooks[1].position=upper.position+Vector3.UP*.025
			room.cooks[2].position=lower.position+Vector3.UP*.025
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir+"/phase_%s.png"%str(stamp))
	room.start_shift(true);room.set_physics_process(false)
	check(not rice.visible and not wrap.visible and rice.collision_layer==0 and wrap.collision_layer==0,"restart hides and disables both until transition")
	print("WORLD21 DOCK ",checks," checks ",failures," failures")
	room.free();quit(int(failures>0))
