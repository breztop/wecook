extends SceneTree
## Deterministic shared NetLink reconciliation on a real restaurant chef.
## Network meal and weak-link tests separately exercise the actual transport.
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
const Player=preload("res://network/player_sync.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func authoritative(player,rep,seq:int,pos:Vector2,epoch:int,yaw:float):
	var values: Array=player.sync.schema.read_from(player)
	values[0]=pos;values[1]=yaw;values[2]=Vector2.ZERO;values[3]=epoch
	rep.applied=values;rep.applied_input_tick=seq;rep.authority_version+=1
	player.sync._reconcile_player(1.0/60.0)
func run():
	var guest=Game.instantiate()
	root.add_child(guest);guest.begin(2,{"mode":"quick","chapter":1});guest.command("advance")
	guest.set_physics_process(false)
	var actor=guest.room.chefs[1]
	var host:=Map.world(Vector2(1,-3))
	actor.position=host+Vector3(-.62,0,.25);actor.face(Vector3.RIGHT)
	var player=Player.new();guest.add_child(player)
	var err: String=player.setup_actor(actor,2,false,func():return Vector2.ZERO,
		func(axis,dt):guest.move_chef(1,axis,dt),func():return true)
	check(err.is_empty(),"restaurant chef registers shared motion")
	if not err.is_empty():quit(1);return
	player.reset(1)
	var sync=player.sync
	var rep=sync._session().state_sync.get_replicator(sync.net_id)
	sync._last_player_tick=10
	sync._player_inputs={8:Vector2.ZERO,9:Vector2.ZERO,10:Vector2.ZERO}
	var expected:=Vector2(host.x,host.z)
	authoritative(player,rep,8,expected,1,PI)
	player._simulate(Vector2.ZERO,1.0/60.0)
	check(player.pos.distance_to(expected)<.01,"shared correction restores stopped authority pose")
	check(not sync._player_inputs.has(8) and sync._player_inputs.has(9),"ACK retires only confirmed samples")
	check(actor.facing.dot(Vector3.FORWARD)>.99 or absf(angle_difference(actor.avatar.rotation.y,PI))<.01,"authority facing restored")
	var stationary:Vector2=player.pos
	authoritative(player,rep,7,expected+Vector2(2,0),1,0.0)
	check(player.pos.is_equal_approx(stationary),"out-of-order ACK cannot move chef backwards")
	# Outstanding replay uses the same collision-aware Chef.drive callback.
	sync._last_player_tick=13
	sync._player_inputs={11:Vector2.RIGHT,12:Vector2.RIGHT,13:Vector2.RIGHT}
	authoritative(player,rep,11,expected,1,PI)
	check(player.pos.x>expected.x and sync._player_inputs.has(12),"outstanding input replayed")
	authoritative(player,rep,13,Vector2(-4,-2),2,0.0)
	check(sync._player_inputs.is_empty() and player.round_id==2,"new round discards previous movement history")
	check(player.pos.is_equal_approx(Vector2(-4,-2)),"new round accepts actual authoritative location")
	guest.queue_free();await process_frame
	print("Restaurant shared guest reconciliation: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
