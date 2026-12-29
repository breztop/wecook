extends SceneTree
const K:=preload("res://kitchen/world/kitchen.gd")
const S:=K.State
const Sync:=preload("res://network/kitchen_sync.gd")
var checks:=0
var failures:=0
func _initialize(): call_deferred("run")
func check(ok:bool,desc:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(desc)
func setup()->K:
	var k:K=load("res://levels/level_19/kitchen.tscn").instantiate()
	root.add_child(k)
	k.start_shift(true)
	k.set_physics_process(false)
	return k
func run():
	var host:=setup()
	await physics_frame
	var left=host.motion.get_node("Device0")
	var right=host.motion.get_node("Device1")
	check(left.cars.size()==4 and right.cars.size()==4,"eight reusable vehicles")
	check(left.direction==1 and right.direction==-1,"opposite lanes")
	check(left.car_center(0,0.0).z < -14 and left.car_center(0,3.6).z > 14,"outside entry/exit")
	check(right.car_center(0,5.0).z > 14 and right.car_center(0,8.6).z < -14,"opposite outside entry/exit")
	check(left.car_center(0,3.7)==Vector3.INF,"car inactive after exit")
	check(left.car_center(0,1.85).is_equal_approx(left.car_center(0,11.85)),"deterministic period")
	left.seek(1.9)
	check(left.signals[0].visible and not left.signals[1].visible,"red during traffic")
	left.seek(6.0)
	check(not left.signals[0].visible and left.signals[1].visible,"green safe window")
	var windows:=0
	for tick in 100:
		var start:=tick*.1
		var safe:=true
		for step in 90:
			var t0:=start+step/60.0
			var t1:=t0+1.0/60.0
			var a:=Vector3(lerpf(-2.95,2.95,step/90.0),.001,.59)
			var b:=Vector3(lerpf(-2.95,2.95,(step+1)/90.0),.001,.59)
			if left.hits(a,b,t0,t1) or right.hits(a,b,t0,t1):
				safe=false
				break
		if safe:windows+=1
	check(windows>=10,"cross-road safe starts at walking speed")
	print("SAFE_CROSSING_STARTS ",windows,"/100 sampled")
	var center:Vector3=left.car_center(0,1.85)
	check(left.hits(center+Vector3(-2,0,0),center+Vector3(2,0,0),1.85,1.86),"swept dash hit")
	check(not left.hits(Vector3(-4,0,.59),Vector3(-4,0,.59),1.85,1.86),"kitchen safe")
	host.state.elapsed=1.85
	host.motion.seek(1.85)
	host.cooks[1].position=center+Vector3.UP*.001
	host.state.hands[1]=S.Item.FISH
	host.drive_actor(1,Vector2.ZERO,1.0/60.0)
	check(host.fallen(1) and host.recovery[1]>0,"host actual death via drive")
	check(host.state.held_item(1)==S.Item.EMPTY,"existing loss of food")
	var guest:=setup()
	guest.flight.replica=true
	guest.state.elapsed=1.85
	guest.motion.seek(1.85)
	guest.cooks[1].position=center+Vector3.UP*.001
	guest.drive_actor(1,Vector2.ZERO,1.0/60.0)
	check(not guest.fallen(1),"replica never decides death")
	var sync:=Sync.new(host)
	var replica:=Sync.new(guest)
	check(replica.apply(sync.snapshot(1,1),1,0)==1,"verify existing snapshot")
	check(guest.fallen(1) and absf(guest.recovery[1]-host.recovery[1])<.002,"guest recovery synced")
	var hs:Dictionary[int,StringName]={}
	host.advance_work(host.recovery[1],hs)
	check(not host.fallen(1) and host.cooks[1].position.distance_to(host.spawns[1].position)<.1,"existing timed respawn")
	host.state.elapsed=1.70
	host.motion.seek(1.70)
	host.cooks[2].position=center+Vector3.UP*.001
	host.advance_work(.15,hs)
	check(host.fallen(2),"idle actor hit in advance")
	host.start_shift(true)
	check(not host.fallen(1) and not host.fallen(2),"reset recovery")
	print("TRAFFIC ",checks," checks ",failures," failures")
	quit(int(failures>0))
