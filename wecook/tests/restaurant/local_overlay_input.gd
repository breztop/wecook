extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
const Player=preload("res://network/player_sync.gd")
class HeldInput extends "res://modes/restaurant/game/local_input.gd":
	var axis:=Vector2.RIGHT
	var working:=true
	func direction(_p):return axis
	func work(_p):return working

var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func step(game,frames:int):
	for i in frames:game._physics_process(1.0/60.0)
func run():
	var game=Game.instantiate()
	root.add_child(game);game.begin(2,{"mode":"career","family":2,"seed":2})
	game.set_physics_process(false)
	var input:=HeldInput.new();input.count=2;game.controls=input;game.ui.controls=input
	var start1:Vector3=game.room.chefs[0].position
	var start2:Vector3=game.room.chefs[1].position
	game.command("shop")
	game.controls.buffer[0]=10.0
	step(game,20)
	check(game.room.chefs[0].position.distance_to(start1)<.01,"market blocks P1 keyboard or gamepad polling")
	check(game.room.chefs[1].position.distance_to(start2)<.01,"same-device P2 also blocked in full-screen market")
	check(not game.controls.buffer.has(0) and game.rules.s.moving.all(func(v):return v<0),"stale queued press is cancelled")
	game.command("back")
	step(game,12)
	check(game.room.chefs[0].position.distance_to(start1)>.25,"ordinary movement restored after market")
	game.begin(2,{"mode":"quick","chapter":1})
	game.set_physics_process(false)
	game.command("advance")
	var s:Dictionary=game.rules.s
	var leaf:int=s.stations.find_custom(func(m):return m.kind=="lettuce")
	var board:int=s.stations.find_custom(func(m):return m.kind=="board")
	var chef=game.room.chefs[0]
	# Real stock loading, followed by a held work key while guide is open.
	game.rules.use(0,leaf);game.rules.use(0,board)
	chef.position=Map.world(s.stations[board].cell+Vector2i.DOWN)
	chef.face(Vector3.FORWARD)
	input.axis=Vector2.ZERO
	check(game.room.aim(0,s).id==board,"test at actual chopping board")
	game.command("guide")
	var before_time:float=s.elapsed
	var before_work:float=s.stations[board].time
	step(game,20)
	check(s.elapsed>before_time+.2 and not s.paused,"guide is local and room clock still runs")
	check(s.stations[board].time==before_work and game.rules.workers[0]<0,"guide masks held chopping input")
	game.command("back")
	step(game,5)
	check(s.stations[board].time==before_work,"held button alone does not reacquire after overlay")
	game.local_action(0,"use")
	step(game,20)
	check(s.stations[board].time>before_work,"fresh press resumes chopping on HUD")
	# The shared PlayerMotion reads a neutral local axis behind a guide, while
	# its independent remote actor callback remains active. The real LAN tests
	# exercise the same NetLink drive loop and reliable release on two peers.
	input.axis=Vector2.RIGHT
	game.command("guide")
	check(game._local_motion_axis()==Vector2.ZERO,"guide masks shared local motion input")
	check(game._motion_active(1),"local overlay does not stop remote actor")
	var remote_chef=game.room.chefs[1]
	remote_chef.position=Map.world(Vector2i(1,-2));remote_chef.velocity=Vector3.ZERO
	start2=remote_chef.position
	var player=Player.new();game.add_child(player)
	var err: String=player.setup_actor(remote_chef,2,true,func(): return Vector2.RIGHT,
		func(axis,dt):game.move_chef(1,axis,dt),func():return game._motion_active(1))
	check(err.is_empty(),"remote shared motion registered")
	for i in 12:player._simulate(Vector2.RIGHT,1.0/60.0)
	check(remote_chef.position.distance_to(start2)>.2,"remote motion continues while guide open")
	game.command("back")
	check(game._local_motion_axis()==Vector2.RIGHT,"shared motion input resumes on HUD")
	game.queue_free();await process_frame
	print("Restaurant local overlays: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
