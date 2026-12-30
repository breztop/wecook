extends SceneTree
## Deterministically inject delayed authoritative poses while running the
## real guest reconciliation/physics; the independent ENet meal test covers
## full serialization, movement and cooking through a weak network.
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)

func run():
	var guest=Game.instantiate()
	root.add_child(guest)
	guest.begin(2,{"mode":"quick","chapter":1})
	guest.command("advance")
	guest.set_physics_process(false)
	guest.link.active=true
	guest.link.host=false
	guest.link.local_slot=1
	guest.frame=1 # Direct deterministic physics without transport sends.
	var actor=guest.room.chefs[1]
	var host_pose:=Map.world(Vector2(1,-3))
	actor.position=host_pose+Vector3(-.62,0,.25)
	actor.face(Vector3.RIGHT)
	actor.velocity=Vector3.ZERO
	var remote_pose:Array=guest.motion()
	remote_pose[1][0]=host_pose
	remote_pose[1][1]=Vector3.FORWARD
	guest.goal=remote_pose.duplicate(true)
	guest.guest_idle_since=8
	# The host acknowledged the neutral input. Earlier pending history
	# belongs to an old predicted pose and must not cause idle overshoot.
	guest.history[8]=actor.position-Vector3(.45,0,.15)
	guest.apply_frame([1,guest.rules.s,remote_pose,8,1])
	check(guest.correction.is_equal_approx(host_pose-actor.position),"idle correction uses current pose")
	check(actor.facing==Vector3.FORWARD,"acknowledged stopped facing converges")
	await physics_frame
	var prior:float=actor.position.distance_to(host_pose)
	for step in 20:
		if step%3==0:
			var seq:=9+step
			guest.history[seq]=actor.position-Vector3(.35,0,.2)
			guest.apply_frame([2+step,guest.rules.s,remote_pose,seq,1])
		guest.guest_step(1.0/60.0,true)
		var now:float=actor.position.distance_to(host_pose)
		check(now<=prior+.003,"idle reconciliation does not oscillate")
		prior=now
		await physics_frame
	check(prior<.05,"stationary guest converges to authoritative sink approach")
	var sink:int=guest.rules.s.stations.find_custom(func(m):return m.kind=="sink")
	check(guest.room.aim(1,guest.rules.s).id==sink,"guest sees the reachable sink after convergence")
	# A moving prediction snapshot already incorporates correction; later
	# outstanding timestamps must shift by exactly the applied displacement.
	guest.guest_idle_since=-1
	actor.position=Map.world(Vector2(0,-2))
	actor.velocity=Vector3.ZERO
	guest.history.clear()
	guest.history[100]=actor.position
	guest.history[101]=actor.position+Vector3(.1,0,0)
	var pending:Vector3=guest.history[101]
	var start:Vector3=actor.position
	remote_pose[1][0]=start+Vector3(.36,0,0)
	guest.apply_frame([40,guest.rules.s,remote_pose,100,1])
	check(guest.history.has(101) and not guest.history.has(100),"ACK retires only acknowledged predictions")
	guest.guest_step(1.0/60.0,true)
	var applied:Vector3=actor.position-start
	check(applied.x>.05 and guest.history[101].is_equal_approx(pending+applied),"future history incorporates real collision-aware correction")
	remote_pose[1][0]=guest.history[101]
	guest.apply_frame([41,guest.rules.s,remote_pose,101,1])
	check(guest.correction.is_zero_approx(),"next acknowledged corrected prediction is not corrected twice")
	# Before the neutral input is acknowledged, an older pose cannot
	# overwrite a chef's fresh local facing.
	guest.guest_idle_since=104
	actor.face(Vector3.RIGHT)
	guest.history[103]=actor.position
	remote_pose[1][0]=actor.position
	remote_pose[1][1]=Vector3.FORWARD
	guest.apply_frame([42,guest.rules.s,remote_pose,103,1])
	check(actor.facing==Vector3.RIGHT,"older ACK cannot revert newly selected direction")
	guest.history[105]=actor.position
	remote_pose[1][0]=Map.world(Vector2(-4,-2))
	guest.apply_frame([43,guest.rules.s,remote_pose,104,1])
	check(actor.position.is_equal_approx(remote_pose[1][0]) and guest.history.is_empty(),"large snap clears stale prediction coordinates")
	guest.link.active=false
	guest.queue_free()
	await process_frame
	print("Restaurant guest reconciliation: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
