extends SceneTree
const K:=preload("res://kitchen/world/kitchen.gd")
const S:=K.State
const Sync:=preload("res://network/kitchen_sync.gd")
const ID:=&"platform_button"
var failures:=0
var checks:=0
func _initialize(): call_deferred("run")
func check(ok:bool, desc:String):
	checks+=1
	if not ok: failures+=1;push_error(desc)
func setup()->K:
	var k:K=load("res://levels/level_18/kitchen.tscn").instantiate()
	root.add_child(k)
	k.start_shift(true)
	k.set_physics_process(false)
	return k
func run():
	var host:=setup()
	await physics_frame
	var d=host.motion.get_node("Platform1")
	var h:=host.state
	var sync:=Sync.new(host)
	var button=host.stations[ID]
	var start:Vector3=d.position
	var upper = host.motion.get_node("Platform0")
	var lower = host.motion.get_node("Platform2")
	var upper_home:Vector3=upper.position
	var lower_home:Vector3=lower.position
	check(host.motion.decks.size()==3 and not host.motion.has_node("Landing0"),"exactly three decks")
	check(d.tiles==Vector2i(3,3) and upper.tiles==Vector2i(9,4) and lower.tiles==Vector2i(9,4),"larger decks")
	check(not upper.area().intersects(d.area()) and not lower.area().intersects(d.area()),"no overlap at upper dock")
	check(absf(upper.area().end.y-d.area().position.y)<.001,"upper docking seam")
	check(host.motion.support(Vector3(0,0,-3.55))==upper and host.motion.support(Vector3(0,0,-3.53))==d,"upper crossing")
	for id in [&"wrap",&"rice",&"beef",&"chicken",ID]:
		check(d.riders.has(id) and host.motion.support(host.stations[id].position)==d,"shuttle station "+str(id))
	var button_home:Vector3=button.position
	host.cooks[1].position=button.position+Vector3(-1.18,0,0)
	check(host.target_for(host.cooks[1])==ID or host._can_reach(host.cooks[1],ID),"button reachable")
	check(not h.accepts(ID,S.Item.BEEF),"button does not accept food")
	check(sync.use(1,sync.stations.find(ID),0)==&"","authoritative button press")
	check(h.slots[ID].timer>0,"timestamp positive")
	check(sync.use(1,sync.stations.find(ID),1)==&"unavailable","cannot reverse mid-motion")
	var passenger:Vector3=host.cooks[1].position
	check(not host.motion.carry(host.cooks[1],passenger,1.75,true),"passenger safely carried")
	h.elapsed=1.75
	host.motion.seek(h.elapsed)
	check(host.cooks[1].position.distance_to(passenger+d.travel*.5)<.01,"passenger travels with shuttle")
	check(button.position.distance_to(button_home+d.travel*.5)<.001,"button moves with shuttle")
	check(upper.position==upper_home and lower.position==lower_home,"fixed kitchens remain fixed")
	check(d.position.distance_to(start+d.travel*.5)<.001,"halfway position")
	var replica:=setup()
	replica.flight.replica=true
	var rs:=Sync.new(replica)
	check(rs.apply(sync.snapshot(1,1),1,0)==1,"snapshot")
	check(replica.motion.get_node("Platform1").position.distance_to(d.position)<.001,"guest deck same frame")
	host.motion.carry(host.cooks[1],host.cooks[1].position,1.75,true)
	h.elapsed=3.5
	host.motion.seek(h.elapsed)
	check(d.position.distance_to(start+d.travel)<.001,"docked")
	check(not lower.area().intersects(d.area()) and absf(lower.area().position.y-d.area().end.y)<.001,"no overlap, lower seam")
	check(host.motion.support(Vector3(0,0,3.53))==d and host.motion.support(Vector3(0,0,3.55))==lower,"lower crossing")
	check(button.position.distance_to(button_home+d.travel)<.001,"button docked")
	check(sync.use(1,sync.stations.find(ID),1)==&"","second press")
	h.elapsed=7.0
	host.motion.seek(h.elapsed)
	check(d.position.distance_to(start)<.001,"returned home")
	check(rs.apply(sync.snapshot(1,2),1,1)==2,"return snapshot")
	check(replica.motion.get_node("Platform1").position.distance_to(d.position)<.001,"return guest same")
	host.cooks[1].position=Vector3(3.54,.001,4.13)
	host.cooks[2].position=Vector3(0,.001,-5.31)
	h.hands[1]=S.Item.BEEF
	var p=host.flight.aim_path(1,Vector2(0,-1))
	check(not host.motion.support(p.target),"aimed into water")
	check(host.flight.launch(1,Vector2(0,-1)),"food thrown")
	host.flight.advance(2.0,{})
	check(h.hands[1]==S.Item.EMPTY and host.flight.food.parcels.is_empty(),"food disappears, not returned")
	host.start_shift(true)
	check(h.slots[ID].timer==0 and d.position.distance_to(start)<.001,"reset")
	print("PLATFORM ",checks," checks ",failures," failures")
	quit(int(failures>0))
