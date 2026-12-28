extends RefCounted

const Match := preload("res://game/versus/versus_match.gd")
const Background := preload("res://game/versus/versus_kitchen.gd")
const Replica := preload("res://network/kitchen_sync.gd")
const Player := preload("res://network/player_sync.gd")
const DIRECTORY := "wecook-1v1"
const VERSION := 1

enum Event { LOAD, ROOM, READY, SEATS, COUNTDOWN, FORFEIT, RESULT }
enum Phase { LOADING, ROOM, COUNTDOWN, PLAYING, RESULTS }
signal room_opened
signal seats_changed
signal countdown_changed(seconds: int)

var session: Node
var background: Background
var phase := Phase.LOADING
var seats := 0
var opponent_score := 0
var round_data := Match.new()
var start_tick := 0
var countdown := 0
var round_id := ""
var quitting := false
var _command: int


func _init(owner_session: Node, command: int) -> void:
	session = owner_session
	_command = command


func _send(event: Event, fields := PackedInt32Array()) -> void:
	var packet := PackedInt32Array([event, session.epoch])
	packet.append_array(fields)
	session.net.command().send(_command, packet.to_byte_array(), session.guest if session.hosting else 1)


func load_host() -> void:
	session._deadline = Time.get_ticks_msec() + 12000
	_send(Event.LOAD)
	session.prepared.emit(0)


# Only the guest's cook is registered with NetLink. Both kitchens use the
# same solo spawn, regardless of which peer controls the cook.
func attach() -> void:
	if session.hosting:
		background = Background.new()
		background.setup(session.world)
	var world := guest_replica().kitchen
	var player := Player.new()
	player.name = "DuelCook"
	player.set_meta("nl_net_id", NLRegistry.EXPLICIT_ID_BASE + 1)
	world.add_child(player)
	session.players.append(player)
	var error := player.setup(world, 1, session.guest, session.hosting)
	if not error.is_empty():
		session.fail("Could not synchronize the kitchen.")


func guest_replica() -> Replica:
	return background.replica if session.hosting else session.replica


func receive(sender: int, data: PackedByteArray) -> void:
	if sender != (session.guest if session.hosting else 1) or data.size() < 8 or data.size() % 4:
		return
	var values := data.to_int32_array()
	if values[1] != session.epoch:
		return
	if session.hosting:
		if values.size() != 2:
			return
		if values[0] == Event.READY:
			_mark_ready(2)
		elif values[0] == Event.FORFEIT and phase == Phase.PLAYING:
			finish(2)
		return
	match values[0]:
		Event.LOAD:
			if phase != Phase.LOADING or session.world != null:
				return
			session.guest = session.net.local_peer()
			session.prepared.emit(0)
			if not session._closing:
				session.synced = true
				session._deadline = Time.get_ticks_msec() + 12000
				session.net.session.time_sync.request_resync()
				session.net.command().send_to_host(session.Message.READY, PackedInt32Array([0, 0]).to_byte_array())
		Event.ROOM:
			if phase == Phase.LOADING and session.synced:
				open_room()
		Event.SEATS:
			if phase in [Phase.ROOM, Phase.RESULTS] and values.size() == 3 and values[2] in [1, 2]:
				seats = values[2]
				seats_changed.emit()
		Event.COUNTDOWN:
			if phase in [Phase.ROOM, Phase.RESULTS] and values.size() == 7:
				_countdown(values[2], data.slice(12).hex_encode())
		Event.RESULT:
			if phase != Phase.PLAYING or values.size() != 3 + 2 * Match.Stat.COUNT or values[2] not in [0, 1, 2]:
				return
			round_data.forfeited = values[2]
			round_data.totals = values.slice(3)
			_results()


func open_room() -> void:
	session._deadline = 0
	phase = Phase.ROOM
	if session.hosting:
		_send(Event.ROOM)
	room_opened.emit()


func ready_up() -> void:
	if phase not in [Phase.ROOM, Phase.RESULTS]:
		return
	if session.hosting:
		_mark_ready(1)
	else:
		_send(Event.READY)


func _mark_ready(side: int) -> void:
	if phase not in [Phase.ROOM, Phase.RESULTS] or seats & side:
		return
	seats |= side
	if seats != 3:
		_send(Event.SEATS, PackedInt32Array([seats]))
		seats_changed.emit()
		return
	var tick: int = session.net.tick() + Match.COUNTDOWN * Engine.physics_ticks_per_second
	var id := Crypto.new().generate_random_bytes(16)
	var fields := PackedInt32Array([tick])
	fields.append_array(id.to_int32_array())
	_send(Event.COUNTDOWN, fields)
	_countdown(tick, id.hex_encode())


func _countdown(tick: int, id: String) -> void:
	phase = Phase.COUNTDOWN
	session.epoch += 1
	round_data = Match.new()
	round_id = id
	opponent_score = 0
	start_tick = tick
	countdown = Match.COUNTDOWN
	session._reset_inputs()
	_reset_kitchen(session.replica)
	if session.hosting:
		_reset_kitchen(background.replica)
	session.players[0].reset(session.epoch)
	countdown_changed.emit(countdown)


func _reset_kitchen(replica: Replica) -> void:
	replica.reset()
	replica.kitchen.start_shift()
	replica.kitchen.set_shift_paused(true)


func tick_countdown(tick: int) -> void:
	if phase != Phase.COUNTDOWN:
		return
	var remaining := ceili(float(start_tick - tick) / Engine.physics_ticks_per_second)
	if remaining <= 0:
		phase = Phase.PLAYING
		session.world.set_shift_paused(false)
		if session.hosting:
			background.world.set_shift_paused(false)
		session._reset_round(round_id)
	elif remaining != countdown:
		countdown = remaining
		countdown_changed.emit(countdown)


func advance(axis: Vector2) -> void:
	var local: Replica = session.replica
	var delta := round_data.next_step(local.kitchen.state.elapsed)
	local.kitchen.drive_actor(1, axis, delta)
	local.kitchen.advance_work(delta, local.holds)
	background.world.advance_work(delta, background.replica.holds)
	opponent_score = background.world.state.score
	local.kitchen.refresh_world()
	if local.kitchen.state.phase == Match.State.Phase.FINISHED:
		finish(0)


func forfeit() -> void:
	if phase != Phase.PLAYING or quitting:
		return
	quitting = true
	if session.hosting:
		finish(1)
	else:
		session._deadline = Time.get_ticks_msec() + 12000
		_send(Event.FORFEIT)


func finish(quit_side: int) -> void:
	if not session.hosting or phase != Phase.PLAYING:
		return
	if quit_side:
		for world in [session.world, background.world]:
			world.state._finish_shift()
			world._on_shift_finished()
	round_data.settle(session.world.state, background.world.state, quit_side)
	session._publish(true)
	var fields := PackedInt32Array([quit_side])
	fields.append_array(round_data.totals)
	_send(Event.RESULT, fields)
	_results()


func _results() -> void:
	phase = Phase.RESULTS
	quitting = false
	seats = 0
	session._round_live = false
	session._deadline = 0
	session._reset_inputs()
	session.finished.emit()
