extends SceneTree
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Sync := preload("res://network/kitchen_sync.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Item := Kitchen.State.Item
const Kind := Kitchen.State.Kind
var room:Kitchen
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(title)
func at_time(t:float)->void:
	room.state.elapsed=t
	room.motion.seek(t)
func cross(actor:int,deck:Node3D,direction:float)->void:
	# Stage a player on the indicated bank, then use real camera-relative movement.
	var start:=Vector3(deck.position.x-direction*(deck.extent.x+.30),.001,0)
	var end:=Vector3(deck.position.x+direction*(deck.extent.x+.30),.001,0)
	var cook:=room.cooks[actor]
	cook.position=start;cook.velocity=Vector3.ZERO
	at_time(fposmod(.15-deck.delay,deck.period))
	await physics_frame
	check(room.motion.support(start)!=null and room.motion.support(end)!=null,"both adjacent banks provide support")
	var right:=room.camera.global_basis.x.slide(Vector3.UP).normalized()
	var back:=room.camera.global_basis.z.slide(Vector3.UP).normalized()
	var moved:=false
	for i in 300:
		var d:=end-cook.position;d.y=0
		if d.length()<.13:moved=true;break
		if room.fallen(actor):break
		var vector:=d.normalized()*minf(1,d.length()*6)
		room.drive_actor(actor,Vector2(vector.dot(right),vector.dot(back)),1.0/60.0)
		room.advance_work(1.0/60.0,{})
		await physics_frame
	check(moved and not room.fallen(actor) and room.motion.support(cook.position)!=null,"real player crosses open bridge "+str(actor))
func _run()->void:
	room=load("res://levels/level_14/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true,false);room.set_physics_process(false)
	await physics_frame
	var count:Dictionary={}
	for st in room.stations.values():count[st.kind]=int(count.get(st.kind,0))+1
	check(count[Kind.PREP]==2 and count[Kind.PAN]==2 and count[Kind.COUNTER]==5,"prep x2, pan x2, five countertops")
	check(room.co_op and room.stations.size()==21 and room.state.rules.allow_falls and room.motion.water_gaps,"actual two-player layout and water physics")
	check(room.stations[&"prep"].position.x>room.motion.bridges[1].position.x and room.stations[&"prep_2"].position.x>room.motion.bridges[1].position.x and room.stations[&"pan"].position.x<0 and room.stations[&"pan_2"].position.x<0,"right prep, middle pans")
	check(room.motion.get_node("Floor0").tiles==Vector2i(4,5) and room.motion.get_node("Floor1").tiles==Vector2i(4,5) and room.motion.get_node("Floor2").tiles==Vector2i(7,5),"small-small-large islands")
	for i in room.motion.bridges.size():
		var deck=room.motion.bridges[i]
		check(is_equal_approx(deck.period,10) and is_equal_approx(deck.open_seconds,7.2),"current 10s/7.2s bridge timing")
		var open_time:=fposmod(.2-deck.delay,deck.period)
		var close_time:=fposmod(deck.open_seconds+.2-deck.delay,deck.period)
		at_time(open_time)
		check(deck.visible and room.motion.support(deck.position)==deck,"open bridge carries actors")
		at_time(close_time)
		check(not deck.visible and room.motion.support(deck.position)==null,"closed bridge removes support")
		var cook:=room.cooks[1]
		cook.position=deck.position;cook.velocity=Vector3.ZERO;room.state.hands[1]=Item.BEEF
		room.drive_actor(1,Vector2.ZERO,1.0/60.0)
		check(room.fallen(1) and room.state.held_item(1)==Item.EMPTY,"closed bridge discards carried food on fall")
		room.advance_work(room.state.rules.respawn_seconds+.01,{})
		check(not room.fallen(1) and room.motion.support(cook.position)!=null,"respawn on safe support")
		# A settled raw ingredient on a retracting bridge is removed.
		at_time(close_time)
		var parcel:=Pass.Parcel.new()
		parcel.item=Item.CUT_BEEF;parcel.owner=1;parcel.target=deck.position;parcel.age=Pass.TIME+.01
		room.flight.food.parcels[1]=parcel
		room.advance_work(.01,{})
		check(not room.flight.food.parcels.has(1),"loose raw ingredient splashes off closed bridge")
	room.start_shift(true,false);room.set_physics_process(false)
	await physics_frame
	await cross(1,room.motion.bridges[0],1.0)
	await cross(2,room.motion.bridges[1],1.0)
	at_time(8.1)
	var sync:=Sync.new(room);var packet:=sync.snapshot(1,1)
	var replica:Kitchen=load("res://levels/level_14/kitchen.tscn").instantiate()
	root.add_child(replica);replica.start_shift(true,false);replica.set_physics_process(false)
	await physics_frame
	var copy:=Sync.new(replica)
	check(sync.stations==copy.stations and copy.apply(packet,1,0)==1 and absf(replica.motion.clock-8.1)<.002 and packet.size()<=1200,"snapshot retains station order and bridge clock")
	replica.free()
	var scenery=room.motion.landscape
	at_time(0.0)
	var before:Vector3=scenery.floats[0].node.position
	at_time(3.0)
	check(scenery.floats.size()==6 and before.distance_to(scenery.floats[0].node.position)>.04,"boat and buoys move from host clock")
	print("LEVEL14_BRIDGES: ",checks," checks, ",failures," failures")
	room.free();quit(int(failures>0))
