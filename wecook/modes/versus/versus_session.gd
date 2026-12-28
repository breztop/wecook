extends "res://modes/room_mode.gd"

const Match := preload("res://modes/versus/versus_match.gd")
const Background := preload("res://modes/versus/versus_kitchen.gd")
enum Event { LOAD, ROOM, READY, SEATS, COUNTDOWN, FORFEIT, RESULT }
enum Phase { LOADING, ROOM, COUNTDOWN, PLAYING, RESULTS }
signal room_opened
signal seats_changed
signal countdown_changed(seconds: int)

var background: Background
var phase := Phase.LOADING
var seats := 0
var opponent_score := 0
var round_data := Match.new()
var start_tick := 0
var countdown := 0
var round_id := ""
var quitting := false


func can_switch() -> bool:
	return phase in [Phase.ROOM, Phase.RESULTS]


func disconnect_reason(reason: String) -> String:
	return "Connection lost. Match void." if phase in [Phase.PLAYING, Phase.COUNTDOWN] else reason


func ready_to_start() -> void:
	open_room()


func reset_round() -> void:
	# Both kitchens have already been reset at the start of the countdown.
	pass


func snapshot(epoch: int, sequence: int) -> PackedByteArray:
	var data := super.snapshot(epoch, sequence)
	data.append_array(PackedInt32Array([session.world.state.score]).to_byte_array())
	return data


func apply_snapshot(data: PackedByteArray, epoch: int, previous: int) -> int:
	if data.size() < 5:
		return previous
	var next := super.apply_snapshot(data.slice(0, -4), epoch, previous)
	if next != previous:
		opponent_score = data.decode_s32(data.size() - 4)
	return next


func _send(event: Event, fields := PackedInt32Array()) -> void:
	var packet := PackedInt32Array([event, session.epoch])
	packet.append_array(fields)
	send(packet.to_byte_array())


func host_enter() -> void:
	_send(Event.LOAD)
	session.prepare_kitchen(entry_level)


# Only the guest's cook is registered with NetLink. Both kitchens use the
# same solo spawn, regardless of which peer controls the cook.
func attach() -> void:
	if session.hosting:
		background = Background.new()
		background.setup(session.world)
	register_player(guest_replica().kitchen, 1, session.guest, NLRegistry.EXPLICIT_ID_BASE + 1)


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
			session.prepare_kitchen(entry_level)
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
	session.wait_for_peer(false)
	phase = Phase.ROOM
	if session.hosting:
		_send(Event.ROOM)
	room_opened.emit()


func ready_up() -> void:
	if session.switch_pending() or phase not in [Phase.ROOM, Phase.RESULTS]:
		return
	if session.hosting:
		_mark_ready(1)
	else:
		_send(Event.READY)


func _mark_ready(side: int) -> void:
	if session.switch_pending() or phase not in [Phase.ROOM, Phase.RESULTS] or seats & side:
		return
	seats |= side
	if seats != 3:
		_send(Event.SEATS, PackedInt32Array([seats]))
		seats_changed.emit()
		return
	var frame: int = session.net.tick() + Match.COUNTDOWN * Engine.physics_ticks_per_second
	var match_id := Crypto.new().generate_random_bytes(16)
	var fields := PackedInt32Array([frame])
	fields.append_array(match_id.to_int32_array())
	_send(Event.COUNTDOWN, fields)
	_countdown(frame, match_id.hex_encode())


func _countdown(frame: int, match_id: String) -> void:
	phase = Phase.COUNTDOWN
	session.prepare_round()
	round_data = Match.new()
	round_id = match_id
	opponent_score = 0
	start_tick = frame
	countdown = Match.COUNTDOWN
	_reset_kitchen(session.replica)
	if session.hosting:
		_reset_kitchen(background.replica)
	session.players[0].reset(session.epoch)
	countdown_changed.emit(countdown)


func _reset_kitchen(replica: Replica) -> void:
	replica.reset()
	replica.kitchen.start_shift()
	replica.kitchen.set_shift_paused(true)


func tick(frame: int) -> void:
	if phase != Phase.COUNTDOWN:
		return
	var remaining := ceili(float(start_tick - frame) / Engine.physics_ticks_per_second)
	if remaining <= 0:
		phase = Phase.PLAYING
		session.world.set_shift_paused(false)
		if session.hosting:
			background.world.set_shift_paused(false)
		session.begin_round(round_id)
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
		session.wait_for_peer()
		_send(Event.FORFEIT)


func finish(quit_side: int) -> void:
	if not session.hosting or phase != Phase.PLAYING:
		return
	if quit_side:
		for world in [session.world, background.world]:
			world.state._finish_shift()
			world._on_shift_finished()
	round_data.settle(session.world.state, background.world.state, quit_side)
	_results()


func _results() -> void:
	session.finish_round()
	if session.hosting:
		var fields := PackedInt32Array([round_data.forfeited])
		fields.append_array(round_data.totals)
		_send(Event.RESULT, fields)
	phase = Phase.RESULTS
	quitting = false
	seats = 0
	session.finished.emit()
