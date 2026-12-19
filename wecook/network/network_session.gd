extends Node

signal prepared(level: int)
signal ready_to_start
signal started
signal paused_changed(paused: bool)
signal finished
signal disconnected(message: String)

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Player := preload("res://network/player_sync.gd")
const Replica := preload("res://network/kitchen_sync.gd")
const VERSION := 4
enum Message { HELLO = 101, LOAD, READY, START, UPDATE, BARRIER, USE, REJECT, ACTION }
enum Action { DASH, THROW, PICK }

var match_log := preload("res://network/match_log.gd").new()
var online := false
var relay_test := false
var active := false
var hosting := false
var guest := 0
var level := 0
var epoch := 0
var synced := false
var world: Kitchen
var replica: Replica
var players: Array[Player] = []
var _sequence := 0
var _deadline := 0
var _held := false
var _use_sequence := 0
var _closing := false
var _pending: Dictionary[int, int] = {}
var _action_error := ""
var _error_until := 0
@onready var net := get_node("/root/NLNetwork")


func _ready() -> void:
	add_child(match_log)
	var config := NLConfig.new()
	config.reconnect_attempts = 0
	config.collect_metrics = true
	net.configure(config)
	net.use_axis_input(8)
	var commands: NLCommand = net.command()
	commands.define(Message.HELLO, "hello", _hello)
	commands.define(Message.LOAD, "load", _load_level, {"host_only": true})
	commands.define(Message.READY, "ready", _ready_peer)
	commands.define(Message.START, "start", _start_peer, {"host_only": true})
	commands.define(Message.UPDATE, "state", _receive, {"host_only": true, "reliable": false})
	commands.define(Message.BARRIER, "transition", _receive, {"host_only": true})
	commands.define(Message.REJECT, "reject", _rejected, {"host_only": true})
	net.define_action(Message.ACTION, "action", _on_action)
	net.define_action(Message.USE, "use", _on_use)
	net.session_started.connect(_connected)
	net.coop_state_changed.connect(_room_state)
	net.peer_left.connect(_lost)
	net.peer_timed_out.connect(_lost)
	net.session_failed.connect(_connection_failed)
	net.action_resolved.connect(_on_action_result)
	net.tick_started.connect(_tick)


func open_room(host: bool, url: String, code: String, password: String, selected: int) -> void:
	if active:
		return
	online = true
	active = true
	hosting = host
	level = selected
	_deadline = Time.get_ticks_msec() + (610000 if host else 35000)
	var options := {"signal_url": url, "game": "wecook", "version": VERSION,
			"relay_candidates_only": relay_test,
			"level": selected, "room": code, "password": password}
	var error: String = net.host_room_with(&"webrtc", 2, options) if host else net.join_room_with(&"webrtc", code, options)
	if not error.is_empty():
		fail(error)


func _room_state(state: int, reason: String) -> void:
	if not online or not active:
		return
	if state == net.CoopState.ENDED:
		fail(reason if reason else "Room closed.")
	elif state == net.CoopState.PLAYING:
		_deadline = Time.get_ticks_msec() + 12000
		_connected(hosting)


func open(host: bool, address: String, port: int, selected: int) -> void:
	if active:
		return
	online = false
	hosting = host
	level = selected
	active = true
	_deadline = 0 if host else Time.get_ticks_msec() + 12000
	var error: String = net.host(&"enet", port, 1) if host else net.join(address, port, &"enet")
	if not error.is_empty():
		fail(tr("Cannot open port %d. Check the address and port.") % port)


func _process(_delta: float) -> void:
	if active and _deadline > 0 and Time.get_ticks_msec() > _deadline:
		fail("Connection timed out. Check the address, port or room capacity.")


func _connected(is_host: bool) -> void:
	if active and not is_host and (not online or net.coop_state == net.CoopState.PLAYING):
		net.command().send_to_host(Message.HELLO, PackedByteArray([VERSION]))


func _hello(sender: int, data: PackedByteArray) -> void:
	if not active or not hosting or sender == 1 or sender == guest:
		return
	if guest != 0 or data != PackedByteArray([VERSION]):
		net.command().send(Message.REJECT, PackedByteArray([int(guest != 0)]), sender)
		# Allow the reliable rejection to arrive before closing an unused slot.
		var session: MultiplayerPeer = net.multiplayer.multiplayer_peer
		await get_tree().create_timer(1.0).timeout
		if active and hosting and net.multiplayer.multiplayer_peer == session and sender != guest:
			net.kick(sender)
		return
	guest = sender
	_deadline = Time.get_ticks_msec() + 12000
	prepared.emit(level)
	if _closing:
		return
	net.command().send(Message.LOAD, PackedByteArray([VERSION, level]), guest)


func _rejected(sender: int, data: PackedByteArray) -> void:
	if sender == 1 and not hosting:
		fail("Room is full." if data == PackedByteArray([1]) else "Incompatible wecook version.")


func _load_level(sender: int, data: PackedByteArray) -> void:
	if not active or hosting or sender != 1 or world != null:
		return
	if data.size() != 2 or data[0] != VERSION or data[1] > 1:
		fail("Incompatible wecook version.")
		return
	level = data[1]
	guest = net.local_peer()
	prepared.emit(level)
	if not _closing:
		synced = true
		_deadline = 0
		net.command().send_to_host(Message.READY)


func attach(kitchen: Kitchen) -> void:
	world = kitchen
	world.networked = true
	world.start_shift(true)
	world.set_shift_paused(true)
	replica = Replica.new(world)
	for actor in [1, 2]:
		var player := Player.new()
		player.name = tr("CookSync%d") % actor
		world.add_child(player)
		players.append(player)
		var error := player.setup(world, actor, 1 if actor == 1 else guest, hosting)
		if not error.is_empty():
			push_error(error)
			fail("Could not synchronize the kitchen.")
			return


func _ready_peer(sender: int, _data: PackedByteArray) -> void:
	if active and hosting and sender == guest and not synced:
		synced = true
		_deadline = 0
		ready_to_start.emit()


func start_round() -> void:
	if not active or not hosting or not synced:
		return
	epoch += 1
	var id := Crypto.new().generate_random_bytes(16)
	var payload := PackedInt32Array([epoch]).to_byte_array()
	payload.append_array(id)
	net.command().send(Message.START, payload, guest)
	_reset_round(id.hex_encode())


func _start_peer(sender: int, data: PackedByteArray) -> void:
	if active and not hosting and synced and sender == 1 and data.size() == 20 and data.decode_s32(0) == epoch + 1:
		epoch += 1
		_reset_round(data.slice(4).hex_encode())


func _reset_round(id: String) -> void:
	match_log.begin(id, "host" if hosting else "guest", "online" if online else "lan", level, VERSION)
	_sequence = 0
	_use_sequence = 0
	_reset_inputs()
	replica.reset()
	world.start_shift(true)
	for player in players:
		player.reset(epoch)
	started.emit()


func set_paused(value: bool) -> void:
	if not hosting or epoch == 0:
		return
	world.set_shift_paused(value)
	replica.holds.clear()
	_reset_inputs()
	_publish(true)
	paused_changed.emit(value)


func _tick(tick: int) -> void:
	if not active or epoch == 0 or world.shift_paused or world.state.phase != Kitchen.State.Phase.RUNNING:
		return
	var actor := 1 if hosting else 2
	world.flight.aiming[actor] = world.controls.throwing(1)
	var axis := world.controls.movement(1, false)
	if world.controls.dash_pressed(1):
		_request(Action.DASH, axis, 0)
	elif world.controls.released_throw(1):
		_request(Action.THROW, axis, world.state.held_item(actor))
	if not hosting:
		world.flight.render()
	var pressed := world.controls.use_held(1) or world.controls.use_pressed(1)
	if pressed != _held:
		var ground := world.flight.nearby(actor) if pressed else 0
		if ground:
			_request(Action.PICK, Vector2.ZERO, ground)
			_held = true
		elif _send_use(actor, pressed):
			_held = pressed
	if hosting:
		world.advance_work(1.0 / Engine.physics_ticks_per_second, replica.holds)
		world.refresh_world()
		if tick % 4 == 0:
			_publish(false)


func _trace_use(kind: String, actor: int, fields: Dictionary) -> void:
	var pos := world.cooks[actor].position
	fields.merge({"x": snappedf(pos.x, 0.001), "z": snappedf(pos.z, 0.001), "hand": world.state.held_item(actor)})
	match_log.record(kind, actor, fields)


func _send_use(actor: int, pressed: bool) -> bool:
	var station := world.target_for(world.cooks[actor]) if pressed else &""
	_use_sequence += 1
	var payload := replica.use_payload(epoch, _use_sequence, pressed, station)
	var request: int = net.request_action(Message.USE, payload)
	_trace_use("send", actor, {"seq": _use_sequence, "request": request, "down": pressed,
		"station": station, "revision": replica.revisions.get(station, -1)})
	if request <= 0:
		return false
	_pending[request] = epoch
	return true


func _request(action: Action, axis: Vector2, expected: int) -> void:
	var payload := PackedInt32Array([epoch, action, roundi(axis.x * 100), roundi(axis.y * 100), expected])
	var request: int = net.request_action(Message.ACTION, payload.to_byte_array())
	if request > 0:
		_pending[request] = epoch


func _on_action(sender: int, data: PackedByteArray) -> StringName:
	if not active or not hosting or epoch == 0 or sender not in [1, guest] or world.shift_paused:
		return &"inactive"
	if data.size() != 20 or data.decode_s32(0) != epoch:
		return &"old_round"
	var actor := 1 if sender == 1 else 2
	var axis := Vector2(data.decode_s32(8), data.decode_s32(12)) / 100
	var expected := data.decode_s32(16)
	if axis.length() > 1.02:
		return &"invalid"
	match data.decode_s32(4):
		Action.DASH:
			if not world.try_dash(actor, axis):
				return &"cooldown"
		Action.THROW:
			if expected != world.state.held_item(actor) or not world.flight.launch(actor, axis):
				return &"cannot_throw"
		Action.PICK:
			if not world.flight.pick(actor, expected):
				return &"out_of_range"
		_:
			return &"invalid"
	replica.holds.erase(actor)
	world.refresh_world()
	_publish(false)
	return &""


func _reset_inputs() -> void:
	_held = world != null and world.controls.use_held(1)
	_pending.clear()
	_error_until = 0


func _on_action_result(request: int, reason: StringName) -> void:
	if _pending.get(request, -1) != epoch:
		return
	_pending.erase(request)
	match_log.record("action", 1 if hosting else 2, {"request": request, "result": "ok" if reason == &"" else reason})
	if reason == &"":
		return
	_action_error = "Move closer" if reason == &"out_of_range" else "Station changed. Try again."
	if reason == &"cooldown":
		_action_error = "Dash recharging"
	elif reason == &"cannot_throw":
		_action_error = "Check ingredient or clear floor"
	_error_until = Time.get_ticks_msec() + 1200


func action_error() -> String:
	return _action_error if Time.get_ticks_msec() < _error_until else ""


func _on_use(sender: int, data: PackedByteArray) -> StringName:
	if not active or not hosting or epoch == 0 or sender not in [1, guest] or world.shift_paused:
		return &"inactive"
	if data.size() < 16 or data.decode_s32(0) != epoch:
		return &"old_round"
	var actor := 1 if sender == 1 else 2
	var before := world.state.held_item(actor)
	var reason := replica.apply_use(actor, data)
	var index := data.decode_s32(12)
	var station: StringName = replica.stations[index] if index >= 0 and index < replica.stations.size() else replica.holds.get(actor, &"")
	_trace_use("resolve", actor, {"seq": data.decode_s32(4), "down": data.decode_s32(8) == 1,
		"station": station, "before": before, "result": "ok" if reason == &"" else reason})
	world.refresh_world()
	if data.decode_s32(8) == 1:
		_publish(false)
	return reason


func _publish(reliable: bool) -> void:
	_sequence += 1
	net.command().send(Message.BARRIER if reliable else Message.UPDATE, replica.snapshot(epoch, _sequence), guest)


func finish_round() -> void:
	if hosting:
		_publish(true)


func _receive(sender: int, data: PackedByteArray) -> void:
	if not active or hosting or sender != 1 or epoch == 0 or world.state.phase == Kitchen.State.Phase.FINISHED:
		return
	var was_paused := world.shift_paused
	var previous_hand := world.state.held_item(2)
	_sequence = replica.apply(data, epoch, _sequence)
	if previous_hand != world.state.held_item(2):
		match_log.record("snapshot", 2, {"frame": _sequence, "before": previous_hand,
			"hand": world.state.held_item(2), "station": world.focused.get(2, &"")})
	if world.state.phase == Kitchen.State.Phase.FINISHED:
		finished.emit()
	elif world.shift_paused != was_paused:
		_reset_inputs()
		paused_changed.emit(world.shift_paused)


func status() -> String:
	var info: Dictionary = net.connection_info(guest if hosting else 1)
	if hosting and info.rtt_ms < 0 and multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.get_peers().has(guest):
		var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(guest)
		if peer != null:
			info.rtt_ms = peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	return "%s  P%d   %s" % [tr("Online") if online else tr("LAN"), 1 if hosting else 2, (tr("%d ms") % info.rtt_ms) if info.rtt_ms >= 0 else tr("Connected")]


func _connection_failed(_reason: String) -> void:
	if online:
		var reason := _reason.trim_prefix("信令错误: ")
		if reason.to_utf8_buffer().size() != reason.length():
			reason = "Partner disconnected." if synced else "Could not connect. Check the server and room."
		fail(reason)
	elif synced:
		fail("The host disconnected.")
	else:
		fail("Connection failed. Check the host address, port and game version.")


func _lost(peer: int) -> void:
	if active and peer == (guest if hosting else 1):
		fail("The other player disconnected.")


func fail(reason: String) -> void:
	if active and not _closing:
		_closing = true
		_disconnect.call_deferred(reason)


func _disconnect(reason: String) -> void:
	if _closing:
		close()
		disconnected.emit(reason)


func close() -> void:
	if not active:
		return
	active = false
	_closing = false
	_deadline = 0
	synced = false
	guest = 0
	epoch = 0
	world = null
	replica = null
	players.clear()
	_reset_inputs()
	net.leave()
