extends Node

const Catalog := preload("res://levels/catalog.gd")

signal map_entered(data: PackedInt32Array)
signal motion(data: PackedFloat32Array)
signal gate_opened(index: int)
var on_map := false
var map_id := 0
var map_tick := 0
var map_start := 0
var _round_live := false
var campaign := preload("res://game/campaign_progress.gd").new()
signal prepared(level: int)
signal ready_to_start
signal started
signal paused_changed(paused: bool)
signal finished
signal disconnected(message: String)

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Player := preload("res://network/player_sync.gd")
const Replica := preload("res://network/kitchen_sync.gd")
const InputTracker := preload("res://network/input_tracker.gd")
const RoomLog := preload("res://network/room_log.gd")
const VersusSession := preload("res://network/versus/versus_session.gd")
var duel: VersusSession
const VERSION := 27
enum Message { HELLO = 101, LOAD, READY, START, UPDATE, BARRIER, USE, REJECT, ACTION, MAP, DRIVE, GATE, SIDES, DUEL }
enum Action { DASH, THROW, PICK, LAUGH }

var match_log := preload("res://network/match_log.gd").new()
var room_log := RoomLog.new()
var _inputs: InputTracker
var _ready_since := -1
var _initial_input := -1
var _input_wait := 0
var _last_reconciles := 0
var _close_reason := "leave"
var online := false
var relay_test := false
var active := false
var hosting := false
var guest := 0
var level := 0
var swapped := false
var epoch := 0
var synced := false
var world: Kitchen
var replica: Replica
var players: Array[Player] = []
var _sequence := 0
var _deadline := 0
var _held := false
var _use_pressed := false
var _dash_pressed := false
var _throw_released := false
var _last_update := 0
var _status_refresh := 0
var _link := ""
var _wait_until_release := false
var _press_request := 0
var _press_time := 0
var _use_sequence := 0
var _closing := false
var _pending: Dictionary[int, int] = {}
var _action_error := ""
var _error_until := 0
@onready var net := get_node("/root/NLNetwork")


func _ready() -> void:
	process_physics_priority = net.process_physics_priority - 1
	add_child(match_log)
	var config := NLConfig.new()
	config.reconnect_attempts = 0
	config.collect_metrics = true
	net.configure(config)
	net.use_axis_input(8)
	var session: NLSession = net.session
	_inputs = InputTracker.new(session.input_sync.schema, config.input_redundancy,
		session.rollback.rb.max_ticks + NLRollbackLayer.AXIS_HOLD_TICKS)
	_inputs.delay_ticks = config.input_delay_ticks
	session.input_sync = _inputs
	session.rollback.input_source = _inputs.input_at
	var commands: NLCommand = net.command()
	commands.define(Message.DUEL, "duel", _duel_peer)
	commands.define(Message.MAP, "map", _map_peer, {"host_only": true})
	commands.define(Message.DRIVE, "drive", _drive_peer, {"host_only": true, "reliable": false})
	commands.define(Message.GATE, "gate", _gate_peer, {"host_only": true})
	commands.define(Message.HELLO, "hello", _hello)
	commands.define(Message.LOAD, "load", _load_level, {"host_only": true})
	commands.define(Message.READY, "ready", _ready_peer)
	commands.define(Message.SIDES, "sides", _sides_peer, {"host_only": true})
	commands.define(Message.START, "start", _start_peer, {"host_only": true})
	commands.define(Message.UPDATE, "state", _receive, {"host_only": true, "reliable": false})
	commands.define(Message.BARRIER, "transition", _receive, {"host_only": true})
	commands.define(Message.REJECT, "reject", _rejected, {"host_only": true})
	net.define_action(Message.ACTION, "action", _on_action)
	net.define_action(Message.USE, "use", _on_use)
	net.session_started.connect(_connected)
	net.coop_state_changed.connect(_room_state)
	net.peer_left.connect(_lost)
	net.peer_timed_out.connect(_timed_out)
	net.session_failed.connect(_connection_failed)
	net.action_resolved.connect(_on_action_result)
	net.tick_started.connect(_tick)


func _duel_peer(sender: int, data: PackedByteArray) -> void:
	if active and not _closing and duel:
		duel.receive(sender, data)


func _hello_bytes() -> PackedByteArray:
	return PackedByteArray([VERSION, VersusSession.VERSION]) if duel else PackedByteArray([VERSION])


func local_actor() -> int:
	return 1 if hosting or duel else 2


func open_room(host: bool, url: String, code: String, password: String, selected: int, versus := false) -> void:
	if active:
		return
	duel = VersusSession.new(self, Message.DUEL) if versus else null
	online = true
	room_log.begin(host, true, VERSION)
	active = true
	hosting = host
	level = selected
	_deadline = Time.get_ticks_msec() + (610000 if host else 35000)
	var options := {"signal_url": url, "game": VersusSession.DIRECTORY if duel else "wecook", "version": VERSION,
			"relay_candidates_only": relay_test,
			"level": selected, "room": code, "password": password}
	var error: String = net.host_room_with(&"webrtc", 2, options) if host else net.join_room_with(&"webrtc", code, options)
	if not error.is_empty():
		fail(error)


func _room_state(state: int, reason: String) -> void:
	if not online or not active:
		return
	if state == net.CoopState.ENDED:
		fail(reason if reason else "Room closed.", "room_closed")
	elif state == net.CoopState.WAITING:
		room_log.event("waiting")
	elif state == net.CoopState.SYNCING:
		room_log.event("syncing")
	elif state == net.CoopState.PLAYING:
		room_log.event("connected")
		_deadline = Time.get_ticks_msec() + 12000
		_connected(hosting)


func open(host: bool, address: String, port: int, selected: int, versus := false) -> void:
	if active:
		return
	duel = VersusSession.new(self, Message.DUEL) if versus else null
	online = false
	room_log.begin(host, false, VERSION)
	hosting = host
	level = selected
	active = true
	_deadline = 0 if host else Time.get_ticks_msec() + 12000
	var error: String = net.host(&"enet", port, 1) if host else net.join(address, port, &"enet")
	if not error.is_empty():
		fail(tr("Cannot open port %d. Check the address and port.") % port)


func _process(_delta: float) -> void:
	if active and _deadline > 0 and Time.get_ticks_msec() > _deadline:
		fail("Connection timed out. Check the address, port or room capacity.", "timeout")


func _connected(is_host: bool) -> void:
	if active and not is_host and (not online or net.coop_state == net.CoopState.PLAYING):
		net.command().send_to_host(Message.HELLO, _hello_bytes())


func _hello(sender: int, data: PackedByteArray) -> void:
	if not active or not hosting or sender == 1 or sender == guest:
		return
	if guest != 0 or data != _hello_bytes():
		net.command().send(Message.REJECT, PackedByteArray([int(guest != 0)]), sender)
		# Allow the reliable rejection to arrive before closing an unused slot.
		var session: MultiplayerPeer = net.multiplayer.multiplayer_peer
		await get_tree().create_timer(1.0).timeout
		if active and hosting and net.multiplayer.multiplayer_peer == session and sender != guest:
			net.kick(sender)
		return
	guest = sender
	if duel:
		duel.load_host()
	else:
		back_to_map()


func back_to_map() -> void:
	if duel or not hosting or not active or not guest or on_map:
		return
	map_id += 1
	var packet := PackedInt32Array([map_id])
	packet.append_array(campaign.data())
	packet.append(int(campaign.all_levels))
	net.command().send(Message.MAP, packet.to_byte_array(), guest)
	_enter_map()


func _map_peer(sender: int, bytes: PackedByteArray) -> void:
	if duel or not active or hosting or sender != 1 or bytes.size() != (4 + 2 * Catalog.NAMES.size()) * 4:
		return
	var values := bytes.to_int32_array()
	if values[-1] not in [0, 1]:
		return
	if values[0] != map_id + 1 or not campaign.apply(values.slice(1, values.size()-1)):
		return
	campaign.all_levels = bool(values[-1])
	map_id += 1
	guest = net.local_peer()
	_enter_map()


func _enter_map() -> void:
	_ready_since = -1
	_input_wait = 0
	_update_route()
	room_log.event("map", {"map": map_id})
	_deadline = 0
	_round_live = false
	on_map = true
	map_tick = 0
	map_start = Time.get_ticks_msec()
	synced = false
	world = null
	replica = null
	players.clear()
	_reset_inputs()
	map_entered.emit(campaign.data())


func drive(p: Vector3, yaw: float, selected: int, speed: Vector3, relocation: int) -> void:
	if _closing:
		return
	map_tick += 1
	var state := PackedFloat32Array([map_id,map_tick,p.x,p.z,yaw,selected,speed.x,speed.z,Time.get_ticks_msec() - map_start,relocation])
	net.command().send(Message.DRIVE,state.to_byte_array(),guest)


func _drive_peer(sender: int, bytes: PackedByteArray) -> void:
	if not on_map or hosting or sender != 1 or bytes.size() != 40:
		return
	var d := bytes.to_float32_array()
	if d[0] == map_id and d[1] > map_tick and int(d[5]) in range(-1, Catalog.NAMES.size()):
		map_tick = int(d[1])
		motion.emit(d)


func open_gate(index: int) -> void:
	net.command().send(Message.GATE,PackedInt32Array([map_id,index]).to_byte_array(),guest)


func _gate_peer(sender: int, bytes: PackedByteArray) -> void:
	if on_map and not hosting and sender == 1 and bytes.size() == 8 and bytes.decode_s32(0) == map_id:
		var index := bytes.decode_s32(4)
		if index in range(4):
			gate_opened.emit(index)


func select_kitchen(index: int) -> void:
	if not on_map or not hosting or not campaign.available(index):
		return
	on_map = false
	level = index
	_deadline = Time.get_ticks_msec() + 12000
	prepared.emit(level)
	if not _closing:
		net.command().send(Message.LOAD, PackedInt32Array([map_id,level]).to_byte_array(), guest)


func _rejected(sender: int, data: PackedByteArray) -> void:
	if sender == 1 and not hosting:
		var full := data == PackedByteArray([1])
		fail("Room is full." if full else "Incompatible wecook version.", "full" if full else "version")


func _load_level(sender: int, data: PackedByteArray) -> void:
	if not active or hosting or sender != 1 or not on_map:
		return
	if data.size() != 8 or data.decode_s32(0) != map_id or data.decode_s32(4) not in range(Catalog.NAMES.size()):
		fail("Incompatible wecook version.")
		return
	on_map = false
	level = data.decode_s32(4)
	guest = net.local_peer()
	prepared.emit(level)
	if not _closing:
		synced = true
		_deadline = 0 if world.level_rules.swap_spawns else Time.get_ticks_msec() + 12000
		net.session.time_sync.request_resync()
		net.command().send_to_host(Message.READY, data)


func attach(kitchen: Kitchen) -> void:
	room_log.event("loading", {"level": level + 1})
	_inputs.clear_stats()
	swapped = false
	world = kitchen
	world.networked = true
	world.flight.replica = not hosting
	world.start_shift(duel == null)
	world.set_shift_paused(true)
	replica = Replica.new(world)
	if duel:
		duel.attach()
		return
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


func _ready_peer(sender: int, data: PackedByteArray) -> void:
	if not active or _closing or not hosting or sender != guest or synced or world == null:
		return
	if _ready_since >= 0 or data != PackedInt32Array([map_id, level]).to_byte_array():
		return
	# READY is reliable. It can arrive while the host still rejects all
	# movement because loading left the two clocks too far apart.
	_ready_since = Time.get_ticks_msec()
	_initial_input = _inputs.latest_tick_for(guest)
	room_log.event("waiting_input")


func _check_input_ready(tick: int) -> void:
	var waited := Time.get_ticks_msec() - _ready_since
	if not _inputs.ready_for_round(guest, tick, _initial_input, waited):
		return
	_input_wait = waited
	_ready_since = -1
	synced = true
	_deadline = 0
	room_log.event("ready", {"waitMs": _input_wait, "skew": _inputs.latest_tick_for(guest) - tick,
		"rejected": _inputs.rejected, "maxSkew": _inputs.max_skew})
	ready_to_start.emit()


func swap_sides() -> void:
	if not hosting or not synced or _round_live or not world.level_rules.swap_spawns:
		return
	swapped = not swapped
	world.set_spawn_order(swapped)
	net.command().send(Message.SIDES, PackedInt32Array([map_id, int(swapped)]).to_byte_array(), guest)


func _sides_peer(sender: int, data: PackedByteArray) -> void:
	if hosting or sender != 1 or not synced or _round_live or not world.level_rules.swap_spawns:
		return
	if data.size() == 8 and data.decode_s32(0) == map_id and data.decode_s32(4) in [0, 1]:
		swapped = data.decode_s32(4) == 1
		world.set_spawn_order(swapped)


func start_round() -> void:
	if duel or not active or not hosting or not synced:
		return
	epoch += 1
	var id := Crypto.new().generate_random_bytes(16)
	var payload := PackedInt32Array([epoch, int(swapped)]).to_byte_array()
	payload.append_array(id)
	net.command().send(Message.START, payload, guest)
	_reset_round(id.hex_encode())


func _start_peer(sender: int, data: PackedByteArray) -> void:
	if not duel and active and not hosting and synced and sender == 1 and data.size() == 24 and data.decode_s32(4) in [0, 1] and data.decode_s32(0) == epoch + 1:
		epoch += 1
		swapped = data.decode_s32(4) == 1
		_reset_round(data.slice(8).hex_encode())


func _reset_round(id: String) -> void:
	var was_live := _round_live
	_round_live = true
	_deadline = 0
	match_log.begin(id, "host" if hosting else "guest", "online" if online else "lan", level, VERSION, relay_test)
	_update_route()
	room_log.event("start", {"level": level + 1, "match": id})
	if hosting and not was_live and match_log.performance:
		match_log.performance.input_wait = _input_wait
		match_log.performance.start_rejected = _inputs.rejected
		match_log.performance.start_skew = _inputs.max_skew
	_input_wait = 0
	_inputs.clear_stats()
	_last_reconciles = players.back().sync.reconciles
	_sequence = 0
	_use_sequence = 0
	_last_update = Time.get_ticks_msec()
	_status_refresh = 0
	_reset_inputs()
	if not duel:
		replica.reset()
		world.set_spawn_order(swapped)
		world.start_shift(true)
		for player in players:
			player.reset(epoch)
	started.emit()


func release_controls() -> void:
	_clear_edges()
	if world == null or epoch == 0:
		return
	world.controls.buffer.clear()
	if _held and not world.shift_paused:
		if _send_use(local_actor(), false):
			_held = false


func set_paused(value: bool) -> void:
	if duel or not hosting or world == null or epoch == 0:
		return
	world.set_shift_paused(value)
	replica.holds.clear()
	_reset_inputs()
	_publish(true)
	paused_changed.emit(value)


func _clear_edges() -> void:
	_use_pressed = false
	_dash_pressed = false
	_throw_released = false


# Clock correction may produce zero or two network ticks per physics frame.
# Sample the buttons before NetLink advances and consume each edge only once.
func _physics_process(_delta: float) -> void:
	if _closing or not _round_live or world == null or world.shift_paused or world.state.phase != Kitchen.State.Phase.RUNNING:
		return
	if not world.controls.use_held(1):
		_wait_until_release = false
	if world.controls.use_pressed(1) and not _wait_until_release:
		_use_pressed = true
	if world.controls.dash_pressed(1):
		_dash_pressed = true
	if world.controls.released_throw(1):
		_throw_released = true


func _tick(tick: int) -> void:
	if not active or _closing:
		return
	if hosting and _ready_since >= 0:
		_check_input_ready(tick)
		return
	if duel:
		duel.tick_countdown(tick)
		if not _round_live:
			return
	if world == null or epoch == 0 or world.shift_paused or world.state.phase != Kitchen.State.Phase.RUNNING:
		return
	if match_log.performance:
		if hosting:
			match_log.performance.rejected = _inputs.rejected
			match_log.performance.max_skew = _inputs.max_skew
		else:
			var sync: NLSynchronizer = players.back().sync
			if sync.reconciles != _last_reconciles:
				_last_reconciles = sync.reconciles
				match_log.performance.correction(sync.prediction_error())
	var actor := local_actor()
	var axis := world.controls.movement(1, false)
	var throw_aim := world.throw_axis(actor, axis, 1)
	# The preview uses the same quantized direction transmitted to the host.
	throw_aim = Vector2(roundi(throw_aim.x * 100), roundi(throw_aim.y * 100)) / 100.0
	world.flight.aim_axes[actor] = throw_aim
	world.flight.aiming[actor] = world.controls.throwing(1)
	if _dash_pressed:
		_request(Action.DASH, axis, 0)
	elif _throw_released:
		_request(Action.THROW, throw_aim, world.state.held_item(actor))
		world._mouse_throw_axis.erase(actor)
	if not hosting:
		world.flight.render()
		var previous := world.focused.get(actor, &"") as StringName
		world.preview_guest_target()
		if previous != world.focused.get(actor):
			world.refresh_world()
	var held := world.controls.use_held(1)
	# A release and a new press can both arrive between simulation ticks.
	# Close the previous hold before sampling the new station and revision.
	if _held and _use_pressed:
		_send_use(actor, false)
		_held = false
	var pressed := _held and held
	if not _held and not _wait_until_release and (_use_pressed or world.controls.buffer.has(1)):
		var available := world.flight.nearby(actor) != 0 or world.target_for(world.cooks[actor]) != &""
		pressed = world.controls.consume_buffered_use(1, _use_pressed, available, 1.0 / Engine.physics_ticks_per_second, world.cooks[actor].dash_left)
	_clear_edges()
	if pressed != _held:
		var ground := world.flight.nearby(actor) if pressed else 0
		if ground:
			_request(Action.PICK, Vector2.ZERO, ground)
			_held = true
		elif _send_use(actor, pressed):
			_held = pressed
		elif pressed:
			world.controls.buffer[1] = 0.0
	if hosting and world.state.phase == Kitchen.State.Phase.RUNNING:
		if duel:
			duel.advance(axis)
		else:
			world.advance_work(1.0 / Engine.physics_ticks_per_second, replica.holds)
			world.refresh_world()
		if tick % 4 == 0 and _round_live:
			_publish(false)


func _trace_use(kind: String, actor: int, fields: Dictionary, target: Kitchen = world) -> void:
	var pos := target.cooks[actor].position
	fields.merge({"x": snappedf(pos.x, 0.001), "z": snappedf(pos.z, 0.001), "hand": target.state.held_item(actor)})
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
	if pressed:
		_press_request = request
		_press_time = Time.get_ticks_msec()
		if not hosting and station != &"" and world.state.can_use(actor, station):
			world.cooks[actor].reach()
	return true


func _request(action: Action, axis: Vector2, expected: int) -> void:
	var payload := PackedInt32Array([epoch, action, roundi(axis.x * 100), roundi(axis.y * 100), expected])
	var request: int = net.request_action(Message.ACTION, payload.to_byte_array())
	if request > 0:
		_pending[request] = epoch
		if action == Action.THROW and not hosting and world.flight._active(local_actor()) and (expected in Kitchen.State.RAW or expected in Kitchen.State.CHOPPED):
			world.cooks[local_actor()].reach()


# Only the authenticated guest can address the second physics space.
func _sender_channel(sender: int) -> Replica:
	if not active or not hosting or not _round_live or world == null or world.shift_paused:
		return null
	if sender == 1:
		return replica
	if not guest or sender != guest:
		return null
	return duel.guest_replica() if duel else replica


func _on_action(sender: int, data: PackedByteArray) -> StringName:
	var channel := _sender_channel(sender)
	if not channel:
		return &"inactive"
	if data.size() != 20 or data.decode_s32(0) != epoch:
		return &"old_round"
	var actor := 1 if sender == 1 or duel else 2
	var target := channel.kitchen
	var axis := Vector2(data.decode_s32(8), data.decode_s32(12)) / 100
	var expected := data.decode_s32(16)
	if axis.length() > 1.02:
		return &"invalid"
	match data.decode_s32(4):
		Action.LAUGH:
			if not target.laugh(actor):
				return &"inactive"
			_publish(false)
			return &""
		Action.DASH:
			if not target.try_dash(actor, axis):
				return &"cooldown"
		Action.THROW:
			if expected != target.state.held_item(actor) or not target.flight.launch(actor, axis):
				return &"cannot_throw"
		Action.PICK:
			if not target.flight.pick(actor, expected):
				return &"out_of_range"
		_:
			return &"invalid"
	channel.holds.erase(actor)
	target.refresh_world()
	_publish(false)
	return &""


func _reset_inputs() -> void:
	_clear_edges()
	_held = false
	_press_request = 0
	_wait_until_release = world != null and world.controls.use_held(1)
	if world != null:
		world.controls.buffer.clear()
		world._mouse_throw_axis.clear()
	_pending.clear()
	_error_until = 0


func _on_action_result(request: int, reason: StringName) -> void:
	if _pending.get(request, -1) != epoch:
		return
	_pending.erase(request)
	if request == _press_request:
		_press_request = 0
		_error_until = 0
		if reason and not hosting:
			world.cooks[local_actor()].cancel_reach()
	match_log.record("action", 1 if hosting else 2, {"request": request, "result": "ok" if reason == &"" else reason})
	if reason == &"":
		return
	_action_error = "Move closer" if reason == &"out_of_range" else "Station changed. Try again."
	if reason == &"unavailable":
		# The authoritative snapshot supplies the specific station hint.
		_action_error = ""
	elif reason == &"cooldown":
		_action_error = "Dash recharging"
	elif reason == &"cannot_throw":
		_action_error = "Check ingredient or clear floor"
	_error_until = Time.get_ticks_msec() + 1200


func action_error() -> String:
	if _press_request and Time.get_ticks_msec() - _press_time > 220:
		return "Waiting for host"
	return _action_error if Time.get_ticks_msec() < _error_until else ""


func _on_use(sender: int, data: PackedByteArray) -> StringName:
	var channel := _sender_channel(sender)
	if not channel:
		return &"inactive"
	if data.size() < 16 or data.decode_s32(0) != epoch:
		return &"old_round"
	var actor := 1 if sender == 1 or duel else 2
	var target := channel.kitchen
	if target.state.phase != Kitchen.State.Phase.RUNNING:
		return &"inactive"
	var before := target.state.held_item(actor)
	var reason := channel.apply_use(actor, data)
	var index := data.decode_s32(12)
	var station: StringName = channel.stations[index] if index >= 0 and index < channel.stations.size() else channel.holds.get(actor, &"")
	_trace_use("resolve", actor, {"seq": data.decode_s32(4), "down": data.decode_s32(8) == 1,
		"station": station, "before": before, "result": "ok" if reason == &"" else reason}, target)
	target.refresh_world()
	if target.state.phase == Kitchen.State.Phase.FINISHED:
		target._on_shift_finished()
	elif data.decode_s32(8) == 1:
		_publish(false)
	return reason


func _publish(reliable: bool) -> void:
	_sequence += 1
	match_log.snapshot(0, world.shift_paused)
	var channel := duel.guest_replica() if duel else replica
	var data := channel.snapshot(epoch, _sequence)
	if duel:
		data.append_array(PackedInt32Array([world.state.score]).to_byte_array())
	net.command().send(Message.BARRIER if reliable else Message.UPDATE, data, guest)


func finish_round() -> void:
	room_log.event("result", {"level": level + 1})
	if hosting:
		_publish(true)


func _receive(sender: int, data: PackedByteArray) -> void:
	if not active or hosting or sender != 1 or world == null or epoch == 0 or not _round_live or world.state.phase == Kitchen.State.Phase.FINISHED:
		return
	var was_paused := world.shift_paused
	var actor := local_actor()
	var previous_hand := world.state.held_item(actor)
	if duel and data.size() < 5:
		return
	var next := replica.apply(data.slice(0, -4) if duel else data, epoch, _sequence)
	if next == _sequence:
		return
	if duel:
		duel.opponent_score = data.decode_s32(data.size() - 4)
	var now := Time.get_ticks_msec()
	match_log.snapshot(next - _sequence - 1, world.shift_paused)
	if now - _last_update > 450 and not was_paused:
		match_log.record("snapshot", 2, {"frame": next, "result": "gap", "revision": now - _last_update})
	_last_update = now
	_sequence = next
	if previous_hand != world.state.held_item(actor):
		match_log.record("snapshot", 2, {"frame": _sequence, "before": previous_hand,
			"hand": world.state.held_item(actor), "station": world.focused.get(actor, &"")})
	if world.state.phase == Kitchen.State.Phase.FINISHED:
		if not duel:
			finished.emit()
	elif world.shift_paused != was_paused:
		_reset_inputs()
		paused_changed.emit(world.shift_paused)


func sample_performance(paused: bool) -> void:
	if not match_log.frame(paused) or not active or net.session == null:
		return
	var info := _link_info()
	_update_route()
	match_log.performance.link(info.rtt_ms, info.jitter_ms, not hosting)


func _update_route() -> void:
	if not online or not active:
		return
	var route := RoomLog.selected_route(multiplayer.multiplayer_peer, guest if hosting else 1)
	room_log.route(route)
	if match_log.performance:
		match_log.performance.observe_route(route)


func status() -> String:
	if not hosting and world and not world.shift_paused and Time.get_ticks_msec() - _last_update > 800:
		return tr("Waiting for host")
	if Time.get_ticks_msec() < _status_refresh:
		return _link
	_status_refresh = Time.get_ticks_msec() + 500
	var info := _link_info()
	var bars := "" if info.rtt_ms < 0 else ("▂▄▆" if info.rtt_ms < 120 else ("▂▄" if info.rtt_ms < 220 else "▂"))
	_link = bars + "  " + "%s  P%d   %s" % [tr("Online") if online else tr("LAN"), 1 if hosting else 2, (tr("%d ms") % info.rtt_ms) if info.rtt_ms >= 0 else tr("Connected")]
	return _link


func _link_info() -> Dictionary:
	var info: Dictionary = net.connection_info(guest if hosting else 1)
	if hosting and info.rtt_ms < 0 and multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.get_peers().has(guest):
		var peer := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(guest)
		if peer != null:
			info.rtt_ms = peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	return info


func _connection_failed(_reason: String) -> void:
	if online:
		var reason := _reason.trim_prefix("信令错误: ")
		var category := "connection_failed"
		match reason:
			"主机已离开", "队友已离开": category = "peer_left"
			"信令连接断开": category = "signal_closed"
			"信令握手超时", "WebRTC 数据通道连接超时": category = "timeout"
			"Room code taken": category = "code_taken"
			"Check room, password and version": category = "join_rejected"
			"Room full or expired": category = "full_or_expired"
		if reason.to_utf8_buffer().size() != reason.length():
			reason = "Partner disconnected." if guest else "Could not connect. Check the server and room."
			if guest and category == "connection_failed":
				category = "disconnected"
		fail(reason, category)
	elif synced:
		fail("The host disconnected.", "peer_left")
	else:
		fail("Connection failed. Check the host address, port and game version.")


func _timed_out(peer: int) -> void:
	if active and peer == (guest if hosting else 1):
		fail("Connection timed out. Check the address, port or room capacity.", "peer_timeout")


func _lost(peer: int) -> void:
	if active and peer == (guest if hosting else 1):
		fail("The other player disconnected.", "peer_left")


func fail(reason: String, category := "connection_failed") -> void:
	if active and not _closing:
		_closing = true
		_close_reason = category
		if duel and duel.phase in [VersusSession.Phase.PLAYING, VersusSession.Phase.COUNTDOWN]:
			reason = "Connection lost. Match void."
		_disconnect.call_deferred(reason)


func _disconnect(reason: String) -> void:
	if _closing:
		close()
		disconnected.emit(reason)


func close() -> void:
	if not active:
		return
	if _ready_since >= 0:
		room_log.event("input_aborted", {"waitMs": Time.get_ticks_msec() - _ready_since,
			"rejected": _inputs.rejected, "maxSkew": _inputs.max_skew}, false)
	room_log.end(_close_reason)
	_close_reason = "leave"
	_ready_since = -1
	_input_wait = 0
	active = false
	_round_live = false
	on_map = false
	map_id = 0
	_closing = false
	_deadline = 0
	synced = false
	guest = 0
	duel = null
	epoch = 0
	world = null
	replica = null
	players.clear()
	_reset_inputs()
	net.leave()
