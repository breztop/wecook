extends "res://modes/room_mode.gd"

const Match := preload("res://modes/versus/versus_match.gd")
enum Event { LOAD, ROOM, READY, SEATS, COUNTDOWN, FORFEIT, RESULT, CONFIG, PROGRESS, FINAL, RESULT_ACK }
enum Phase { LOADING, ROOM, COUNTDOWN, PLAYING, RESULTS }
signal room_opened
signal seats_changed
signal countdown_changed(seconds: int)
signal duration_changed(seconds: int)

# The first arena is a trusted-friend score race: the host coordinates the
# match, each peer owns its own solo kitchen. No opponent world is created.
var phase := Phase.LOADING
var seats := 0
var duration_seconds := Match.DURATION
var arena_title := "Sashimi Street"
var arena_help := "Same orders, separate kitchens."
var opponent_score := 0
var opponent_served := 0
var opponent_missed := 0
var round_data := Match.new()
var start_tick := 0
var countdown := 0
var round_id := ""
var quitting := false
var _source_rules: Kitchen.State.Rules
var _report_sequence := 0
var _peer_sequence := -1
var _peer_stats := PackedInt32Array()
var _peer_final := PackedInt32Array()
var _local_final := PackedInt32Array()
var _last_report := PackedInt32Array()
var _next_report_at := 0.0
var _final_wait_until := 0
var _ack_deadline := 0


func can_switch() -> bool:
	return not _ack_deadline and phase in [Phase.ROOM, Phase.RESULTS]


func disconnect_reason(reason: String) -> String:
	return "Connection lost. Match void." if phase in [Phase.PLAYING, Phase.COUNTDOWN] else reason


func ready_to_start() -> void:
	open_room()


func rules_for(source: Kitchen.State.Rules) -> Kitchen.State.Rules:
	_source_rules = source
	return Match.rules_for(source, duration_seconds)


func set_duration(seconds: int) -> bool:
	if not Match.valid_duration(seconds) or (session and not session.hosting):
		return false
	if phase not in [Phase.LOADING, Phase.ROOM, Phase.RESULTS] or seats:
		return false
	_apply_duration(seconds)
	if session and phase != Phase.LOADING:
		_send(Event.CONFIG, PackedInt32Array([duration_seconds]))
	return true


func _apply_duration(seconds: int) -> void:
	duration_seconds = seconds
	if session and is_instance_valid(session.world) and _source_rules:
		session.world.level_rules = Match.rules_for(_source_rules, duration_seconds)
	duration_changed.emit(duration_seconds)


func reset_round() -> void:
	# The local kitchen is already reset when the shared countdown starts.
	pass


func _send(event: Event, fields := PackedInt32Array()) -> void:
	var packet := PackedInt32Array([event, session.epoch])
	packet.append_array(fields)
	send(packet.to_byte_array())


func host_enter() -> void:
	_send(Event.LOAD, PackedInt32Array([duration_seconds]))
	session.prepare_kitchen(entry_level)


func attach() -> void:
	# Kitchen is controlled in local_frame() on this peer only. Neither
	# remote input prediction nor hidden guest simulation is needed.
	session.world.flight.replica = false


func receive(sender: int, data: PackedByteArray) -> void:
	if sender != (session.guest if session.hosting else 1) or data.size() < 8 or data.size() % 4:
		return
	var values := data.to_int32_array()
	if values[1] != session.epoch:
		return
	if session.hosting:
		match values[0]:
			Event.RESULT_ACK:
				if values.size() == 2 and _ack_deadline:
					_ack_deadline = 0
					session.finished.emit()
			Event.READY:
				if values.size() == 2:
					_mark_ready(2)
			Event.PROGRESS, Event.FINAL:
				_accept_report(values, values[0] == Event.FINAL)
			Event.FORFEIT:
				if _accept_report(values, false):
					finish(2)
		return
	match values[0]:
		Event.LOAD:
			if phase != Phase.LOADING or session.world != null or values.size() != 3 or not Match.valid_duration(values[2]):
				return
			_apply_duration(values[2])
			session.prepare_kitchen(entry_level)
		Event.ROOM:
			if values.size() == 2 and phase == Phase.LOADING and session.synced:
				open_room()
		Event.CONFIG:
			if phase in [Phase.ROOM, Phase.RESULTS] and values.size() == 3 and Match.valid_duration(values[2]) and not seats:
				_apply_duration(values[2])
		Event.SEATS:
			if phase in [Phase.ROOM, Phase.RESULTS] and values.size() == 3 and values[2] in [1, 2]:
				seats = values[2]
				seats_changed.emit()
		Event.COUNTDOWN:
			if phase in [Phase.ROOM, Phase.RESULTS] and values.size() == 8 and Match.valid_duration(values[3]):
				_countdown(values[2], data.slice(16).hex_encode(), values[3])
		Event.PROGRESS:
			_accept_report(values, false)
		Event.RESULT:
			if phase != Phase.PLAYING or values.size() != 3 + 2 * Match.Stat.COUNT or values[2] not in [0, 1, 2]:
				return
			var host_stats := values.slice(3, 3 + Match.Stat.COUNT)
			var guest_stats := values.slice(3 + Match.Stat.COUNT)
			var rules: Kitchen.State.Rules = session.world.state.rules
			if not Match.valid_stats(host_stats, rules) or not Match.valid_stats(guest_stats, rules):
				return
			if values[2] == 0 and (_local_final.is_empty() or guest_stats != _local_final):
				return
			round_data.settle_stats(host_stats, guest_stats, values[2])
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
	var fields := PackedInt32Array([frame, duration_seconds])
	fields.append_array(match_id.to_int32_array())
	_send(Event.COUNTDOWN, fields)
	_countdown(frame, match_id.hex_encode(), duration_seconds)


func _countdown(frame: int, match_id: String, seconds: int) -> void:
	_apply_duration(seconds)
	phase = Phase.COUNTDOWN
	session.prepare_round()
	round_data = Match.new(duration_seconds)
	round_id = match_id
	opponent_score = 0
	opponent_served = 0
	opponent_missed = 0
	_report_sequence = 0
	_peer_sequence = -1
	_peer_stats = PackedInt32Array()
	_peer_final = PackedInt32Array()
	_local_final = PackedInt32Array()
	_last_report = PackedInt32Array()
	_next_report_at = 0.0
	_final_wait_until = 0
	start_tick = frame
	countdown = Match.COUNTDOWN
	session.replica.reset()
	session.world.start_shift()
	session.world.set_shift_paused(true)
	countdown_changed.emit(countdown)


func tick(frame: int) -> void:
	if _ack_deadline and Time.get_ticks_msec() >= _ack_deadline:
		# Older guests do not acknowledge results.
		_ack_deadline = 0
		session.finished.emit()
		return
	if phase == Phase.COUNTDOWN:
		var remaining := ceili(float(start_tick - frame) / Engine.physics_ticks_per_second)
		if remaining <= 0:
			phase = Phase.PLAYING
			session.world.set_shift_paused(false)
			session.begin_round(round_id)
		elif remaining != countdown:
			countdown = remaining
			countdown_changed.emit(countdown)
	elif phase == Phase.PLAYING and _final_wait_until and Time.get_ticks_msec() >= _final_wait_until:
		# Do not fabricate a score when a peer never reports its final tally.
		session.fail("Connection lost. Match void.")


## Run once per local physics frame, not once for every network catch-up tick.
## The shared clock fixes the deadline; a missed local frame advances timers
## without allowing a large catch-up movement or repeated input edge.
func local_frame() -> void:
	if phase != Phase.PLAYING or not _local_final.is_empty():
		return
	var world: Kitchen = session.world
	var hz := Engine.physics_ticks_per_second
	var desired: int = clampi(session.net.tick() - start_tick + 1, 0, duration_seconds * hz)
	var target := float(desired) / hz
	var delta := target - world.state.elapsed
	if delta > 0.0:
		var active_delta := minf(delta, 2.0 / hz)
		if delta > active_delta:
			world.advance_work(delta - active_delta, {})
		if world.state.phase == Match.State.Phase.RUNNING:
			world._step(active_delta)
		round_data.ticks = desired
		world.refresh_world()
	# Each peer sends only score/progress as a heartbeat and on change.
	var stats := Match.stats_for(world.state)
	if stats != _last_report or world.state.elapsed >= _next_report_at:
		_send_report(Event.PROGRESS, stats)
		_last_report = stats
		_next_report_at = world.state.elapsed + 0.5
	if world.state.phase == Match.State.Phase.FINISHED:
		_local_final = stats
		world.set_shift_paused(true)
		_final_wait_until = Time.get_ticks_msec() + 12000
		if session.hosting:
			finish(0)
		else:
			_send_report(Event.FINAL, stats)


func _send_report(event: Event, stats: PackedInt32Array) -> void:
	_report_sequence += 1
	var fields := PackedInt32Array([_report_sequence])
	fields.append_array(stats)
	_send(event, fields)


func _accept_report(values: PackedInt32Array, final: bool) -> bool:
	if phase != Phase.PLAYING or values.size() != 3 + Match.Stat.COUNT or values[2] <= _peer_sequence or not _peer_final.is_empty():
		return false
	var stats := values.slice(3)
	if not Match.valid_stats(stats, session.world.state.rules, _peer_stats):
		return false
	if final:
		var end_tick := start_tick + duration_seconds * Engine.physics_ticks_per_second
		if not session.hosting or session.net.tick() < end_tick - 2 * Engine.physics_ticks_per_second:
			return false
	_peer_sequence = values[2]
	_peer_stats = stats
	opponent_score = stats[Match.Stat.SCORE]
	opponent_served = stats[Match.Stat.SERVED]
	opponent_missed = stats[Match.Stat.MISSED]
	if final:
		_peer_final = stats
		finish(0)
	return true


func forfeit() -> void:
	if phase != Phase.PLAYING or quitting:
		return
	quitting = true
	if session.hosting:
		finish(1)
	else:
		session.wait_for_peer()
		_send_report(Event.FORFEIT, Match.stats_for(session.world.state))


func finish(quit_side: int) -> void:
	if not session.hosting or phase != Phase.PLAYING:
		return
	if quit_side == 0 and (_local_final.is_empty() or _peer_final.is_empty()):
		return
	if quit_side:
		_freeze_local()
		_local_final = Match.stats_for(session.world.state)
		var last := _peer_stats if not _peer_stats.is_empty() else PackedInt32Array([0, 0, 0, 0, 0])
		round_data.settle_stats(_local_final, last, quit_side)
	else:
		round_data.settle_stats(_local_final, _peer_final, 0)
	_results()


func _freeze_local() -> void:
	var world: Kitchen = session.world
	if world.state.phase != Match.State.Phase.FINISHED:
		world.state._finish_shift()
		world._on_shift_finished()
	world.set_shift_paused(true)


func _results() -> void:
	_freeze_local()
	session.finish_round()
	if session.hosting:
		var fields := PackedInt32Array([round_data.forfeited])
		fields.append_array(round_data.totals)
		_send(Event.RESULT, fields)
	phase = Phase.RESULTS
	quitting = false
	seats = 0
	_final_wait_until = 0
	# Do not offer the host an immediate exit before the guest sees the forfeit.
	if round_data.forfeited == 1:
		if session.hosting:
			_ack_deadline = Time.get_ticks_msec() + 2000
			return
		_send(Event.RESULT_ACK)
	session.finished.emit()
