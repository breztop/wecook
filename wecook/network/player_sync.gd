extends Node

const Kitchen := preload("res://kitchen/world/kitchen.gd")

# NetLink predicts the horizontal plane. CharacterBody3D still resolves the
# actual walls, counters and other cook on every simulation step.
var pos := Vector2.ZERO
var speed := Vector2.ZERO
var yaw := 0.0
var round_id := 0
var actor: int
var kitchen: Kitchen
var sync := NLSynchronizer.new()


func setup(world: Kitchen, id: int, peer: int) -> String:
	actor = id
	kitchen = world
	sync.name = "Motion"
	sync.owner_peer = peer
	add_child(sync)
	sync.add_vec2("pos", 16.0, 0.002).add_angle("yaw").add_vec2("speed", 8.0, 0.01).add_varint("round_id")
	sync.configure_player_input(_read_axis, _simulate, &"pos", &"yaw", &"round_id")
	reset(0)
	return sync.commit()


func reset(epoch: int) -> void:
	var cook := kitchen.cooks[actor]
	round_id = epoch
	pos = Vector2(cook.position.x, cook.position.z)
	speed = Vector2.ZERO
	yaw = cook.avatar.rotation.y
	sync.reset_player_input()


func _read_axis() -> Vector2:
	return kitchen.controls.movement(1, false) if _running() else Vector2.ZERO


func _running() -> bool:
	return not kitchen.shift_paused and kitchen.state.phase == Kitchen.State.Phase.RUNNING


func _simulate(axis: Vector2, delta: float) -> void:
	if not _running():
		return
	var cook := kitchen.cooks[actor]
	cook.position.x = pos.x
	cook.position.z = pos.y
	cook.velocity.x = speed.x
	cook.velocity.z = speed.y
	cook.avatar.rotation.y = yaw
	kitchen.drive_actor(actor, axis, delta)
	pos = Vector2(cook.position.x, cook.position.z)
	speed = Vector2(cook.velocity.x, cook.velocity.z)
	yaw = cook.avatar.rotation.y


func _process(delta: float) -> void:
	if not _running():
		return
	var display := sync.player_display_position(delta)
	var cook := kitchen.cooks[actor]
	if not sync.is_local_owned() and sync.is_remote_authority():
		cook.position.x = pos.x
		cook.position.z = pos.y
		cook.facing = Vector3(sin(yaw), 0, cos(yaw))
	cook.avatar.position.x = display.x - cook.position.x
	cook.avatar.position.z = display.y - cook.position.z
	cook.avatar.rotation.y = sync.player_display_angle()
