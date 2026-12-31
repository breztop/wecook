extends Node

const Kitchen := preload("res://kitchen/world/kitchen.gd")
# Shared movement: preserve the 2 mm step across maps wider than ±16 m.
const POSITION_HALF_RANGE := 32.0
const POSITION_TOLERANCE := 0.002

# NetLink predicts the horizontal plane. CharacterBody3D still resolves the
# actual walls, counters and other cook on every simulation step.
var pos := Vector2.ZERO
var speed := Vector2.ZERO
var dash_ms := 0
var cooldown_ms := 0
var dash_axis := Vector2.ZERO
var impacts := 0
var yaw := 0.0
var round_id := 0
var authority := false
var actor: int
var kitchen: Kitchen
var cook: Kitchen.Cook
var _axis: Callable
var _drive: Callable
var _active: Callable
var _presentation: Callable
var sync := NLSynchronizer.new()


func setup(world: Kitchen, id: int, peer: int, is_host: bool) -> String:
	actor = id
	kitchen = world
	world.respawned.connect(func(number):
		if number == actor: reset(round_id)
	)
	return setup_actor(world.cooks[id],peer,is_host,
		func():return world.controls.movement(1,false),
		func(axis,dt):world.drive_actor(id,axis,dt),
		func(): return not world.fallen(id) and not world.shift_paused and world.state.phase == Kitchen.State.Phase.RUNNING,
		func(presented):return world.motion.presentation_peer_position(cook,presented) if world.motion and world.motion.has_method("presentation_peer_position") else presented)


# Any kitchen mode supplies its own collision/environment drive callback. The
# shared NetLink tick, prediction replay, dash metadata and presentation are
# identical regardless of player count or mode rules.
func setup_actor(body: Kitchen.Cook, peer: int, is_host: bool, read_axis: Callable, drive: Callable, active: Callable, presentation := Callable()) -> String:
	cook = body
	authority = is_host
	_axis = read_axis
	_drive = drive
	_active = active
	_presentation = presentation
	sync.name = "Motion"
	sync.owner_peer = peer
	add_child(sync)
	sync.add_vec2("pos", POSITION_HALF_RANGE, POSITION_TOLERANCE).add_angle("yaw").add_vec2("speed", 12.0, 0.01).add_varint("round_id")
	sync.add_varint("dash_ms").add_varint("cooldown_ms").add_vec2("dash_axis", 1.1, 0.01).add_varint("impacts")
	sync.configure_player_input(_read_axis, _simulate, &"pos", &"yaw", &"round_id")
	reset(0)
	return sync.commit()


func reset(epoch: int) -> void:
	round_id = epoch
	dash_ms = 0
	cooldown_ms = 0
	dash_axis = Vector2.ZERO
	impacts = 0
	pos = Vector2(cook.position.x, cook.position.z)
	speed = Vector2.ZERO
	yaw = cook.avatar.rotation.y
	sync.reset_player_input()


func _read_axis() -> Vector2:
	return _axis.call() if _running() else Vector2.ZERO


func _running() -> bool:
	return _active.is_valid() and _active.call()


func _restore_motion(cook: Kitchen.Cook) -> void:
	cook.dash_left = dash_ms / 1000.0
	cook.cooldown = cooldown_ms / 1000.0
	cook.dash_direction = Vector3(dash_axis.x, 0, dash_axis.y).normalized()
	cook.impact = impacts


func _simulate(axis: Vector2, delta: float) -> void:
	if not _running():
		return
	cook.position.x = pos.x
	cook.position.z = pos.y
	cook.velocity.x = speed.x
	cook.velocity.z = speed.y
	if not authority:
		_restore_motion(cook)
		cook.avatar.rotation.y = yaw
		if axis.is_zero_approx(): cook.facing = Vector3(sin(yaw),0,cos(yaw))
	_drive.call(axis,delta)
	pos = Vector2(cook.position.x, cook.position.z)
	speed = Vector2(cook.velocity.x, cook.velocity.z)
	dash_ms = roundi(cook.dash_left * 1000)
	cooldown_ms = roundi(cook.cooldown * 1000)
	dash_axis = Vector2(cook.dash_direction.x, cook.dash_direction.z)
	impacts = cook.impact
	yaw = cook.avatar.rotation.y


func _process(delta: float) -> void:
	if not _running():
		return
	var display := sync.player_display_position(delta)
	if not sync.is_local_owned() and sync.is_remote_authority():
		_restore_motion(cook)
		var presented := Vector3(pos.x,cook.position.y,pos.y)
		if _presentation.is_valid():
			var filtered:Vector3 = _presentation.call(presented)
			if filtered != presented:
				presented = filtered
				display = Vector2(filtered.x,filtered.z)
		cook.position.x = presented.x
		cook.position.z = presented.z
		cook.facing = Vector3(sin(yaw), 0, cos(yaw))
	cook.avatar.position.x = display.x - cook.position.x
	cook.avatar.position.z = display.y - cook.position.z
	cook.avatar.rotation.y = sync.player_display_angle()
