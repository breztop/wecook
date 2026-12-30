extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
const Network=preload("res://addons/netlink/nodes/nl_network.gd")
class HeldInput extends "res://modes/restaurant/game/local_input.gd":
	var axis:=Vector2.RIGHT
	var working:=true
	func direction(_p):return axis
	func work(_p):return working

var checks:=0
var failures:=0
var packets:Array=[]
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func step(game,frames:int):
	for i in frames:game._physics_process(1.0/60.0)
func capture(data:PackedByteArray,target:int,_reliable:bool):
	var reader:=NLBitReader.new(data)
	var command:=reader.read_varint()
	reader.read_varint()
	var payload:=reader.read_blob()
	if command==game_input_message():
		packets.append([target,bytes_to_var(payload)])
func game_input_message()->int:
	return preload("res://modes/restaurant/network/network_session.gd").Msg.INPUT

func run():
	var game=Game.instantiate()
	root.add_child(game);game.begin(2,{"mode":"career","family":2,"seed":2})
	game.set_physics_process(false)
	var input:=HeldInput.new();input.count=2;game.controls=input;game.ui.controls=input
	var start1:Vector3=game.room.chefs[0].position
	var start2:Vector3=game.room.chefs[1].position
	game.command("shop")
	game.pending_use[0]=Time.get_ticks_msec()+10000
	step(game,20)
	check(game.room.chefs[0].position.distance_to(start1)<.01,"market blocks P1 keyboard or gamepad polling")
	check(game.room.chefs[1].position.distance_to(start2)<.01,"same-device P2 also blocked in full-screen market")
	check(game.pending_use[0]==0 and game.rules.s.moving.all(func(v):return v<0),"stale queued press is cancelled")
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
	step(game,20)
	check(s.stations[board].time>before_work,"chopping resumes on HUD")
	# Host's local guide cannot prevent a remote chef from moving.
	game.link.active=true;game.link.host=true;game.link.playing=false
	game.controls.count=1
	input.axis=Vector2.RIGHT
	var remote_chef=game.room.chefs[1]
	remote_chef.position=Map.world(Vector2i(1,-2));remote_chef.velocity=Vector3.ZERO
	chef.velocity=Vector3.ZERO;start1=chef.position;start2=remote_chef.position
	game.command("guide")
	game.remote[1]=[Time.get_ticks_msec(),Vector2.RIGHT,false]
	step(game,12)
	check(chef.position.distance_to(start1)<.01,"host local chef blocked")
	check(remote_chef.position.distance_to(start2)>.2,"remote chef drives normally while host reads")
	game.link.active=false
	game.queue_free();await process_frame
	# Real serialized INPUT packets from the guest carry neutral input
	# during a local overlay, rather than pausing the host.
	var guest=Game.instantiate()
	var transport=Network.new();root.add_child(transport);guest.link.net=transport
	root.add_child(guest);guest.begin(2,{"mode":"career","family":2,"seed":2})
	guest.set_physics_process(false)
	var guest_input:=HeldInput.new();guest_input.count=1;guest.controls=guest_input;guest.ui.controls=guest_input
	guest.link.active=true;guest.link.host=false;guest.link.local_slot=1
	transport.command().is_host=false;transport.command().send_bytes=capture
	guest.command("guide")
	var at:Vector3=guest.room.chefs[1].position
	step(guest,12)
	check(packets.size()>=5 and packets.all(func(p):return p[0]==1 and p[1][1]==Vector2.ZERO and p[1][2]==false),"guest sends neutral movement and work packets")
	check(guest.room.chefs[1].position.distance_to(at)<.01,"guest prediction stays stationary behind guide")
	guest.command("back");packets.clear()
	step(guest,12)
	check(packets.size()>=5 and packets.all(func(p):return p[1][1]==Vector2.RIGHT and p[1][2]==true),"guest packets restore input on return")
	check(guest.room.chefs[1].position.distance_to(at)>.2,"guest prediction resumes")
	guest.link.active=false;guest.queue_free();transport.queue_free()
	await process_frame
	print("Restaurant local overlays: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
