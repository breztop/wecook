extends Node

signal changed
signal started
signal finished
signal closed(reason: String)
signal notice(message: String)

const Shift := preload("res://game/shift_controller.gd")
const Controls := preload("res://game/local_input.gd")
const CookInput := Controls.CookInput
const Snapshot := preload("res://game/kitchen_snapshot.gd")
const Connection := preload("res://game/netlink_connection.gd")
const HOST := 1
const VERSION := 1
const PORT := 7790
const INPUT_TIMEOUT := 350
const LOAD_TIMEOUT := 20000
const CONNECT_TIMEOUT := 20000
const INVITE_TIMEOUT := 600000

enum Phase { CLOSED, CONNECTING, LOBBY, LOADING, RUNNING, RESULT }

class PlayerInput:
	var direction := Vector2.ZERO
	var movement_sequence := -1
	var use_sequence := -1
	var last_input := 0
	var pressed := false
	var held := false

	func consume(now: int) -> CookInput:
		if now - last_input > INPUT_TIMEOUT:
			direction = Vector2.ZERO
			held = false
		var input := CookInput.new(direction, pressed, held)
		pressed = false
		return input


var phase := Phase.CLOSED
var hosting := false
var public_room := false
var invite := ""
var level_id: StringName
var seats: Dictionary[int, int] = {}
var capacity := 2
var starting_players := 0
var roster_changed := false

var _connection: Connection
var _shift: Shift
var _prepare_level: Callable
var _controls := Controls.new()
var _loaded: Dictionary[int, bool] = {}
var _inputs: Dictionary[int, PlayerInput] = {}
var _signature := 0
var _round := 0
var _tick := 0
var _last_snapshot := -1
var _locked := false
var _ready := false
var _auto_start := false
var _input_blocked := false
var _wait_for_release := false
var _use_sent := false
var _deadline := 0
var _load_error := ""


func configure(shift: Shift, prepare_level: Callable) -> void:
	_shift = shift
	_prepare_level = prepare_level
	_connection = Connection.new()
	_connection.name = "NetLinkConnection"
	add_child(_connection)
	_connection.ready_to_join.connect(_transport_ready)
	_connection.peer_departed.connect(_peer_left)
	_connection.failed.connect(_transport_failed)
	_connection.invite_ready.connect(_invite_ready)
	_shift.authority_finished.connect(_complete_match)
	_shift.online_input_blocked.connect(block_input)


func available() -> bool:
	return _connection.available()


func signal_url() -> String:
	return _connection.signal_url()


func open(create: bool, internet: bool, players: int, address: String, port: int) -> void:
	if phase != Phase.CLOSED:
		return
	if not available():
		closed.emit("NetLink is unavailable. Install it before playing online.")
		return
	if internet and signal_url().is_empty():
		closed.emit("Public rooms need a signaling address.")
		return
	if port < 1 or port > 65535 or players < 2 or players > 4:
		closed.emit("Choose 2–4 players and a port between 1 and 65535.")
		return
	hosting = create
	public_room = internet
	capacity = players
	_round = 0
	phase = Phase.CONNECTING
	_deadline = Time.get_ticks_msec() + (INVITE_TIMEOUT if internet and create else CONNECT_TIMEOUT)
	if hosting:
		seats[HOST] = 1
	var error := _connection.open(create, internet, players, address, port)
	if not error.is_empty():
		close(error)
	else:
		changed.emit()


func close(reason := "") -> void:
	if phase == Phase.CLOSED:
		return
	phase = Phase.CLOSED
	_ready = false
	_locked = false
	_auto_start = false
	_deadline = 0
	invite = ""
	level_id = &""
	seats.clear()
	_clear_round()
	_connection.close()
	var message := _load_error if not reason.is_empty() and not _load_error.is_empty() else reason
	_load_error = ""
	closed.emit(message)


func select_level(id: StringName) -> void:
	if not hosting or (phase != Phase.LOBBY and phase != Phase.LOADING) or id == level_id:
		return
	level_id = id
	_auto_start = false
	_prepare_if_full()


func ready_count() -> int:
	return _loaded.size()


func can_start() -> bool:
	return hosting and phase == Phase.LOADING and _loaded.size() == seats.size()


func start_match() -> void:
	if not can_start():
		return
	_locked = true
	_auto_start = false
	starting_players = seats.size()
	roster_changed = false
	for seat in _seat_ids():
		_inputs[seat] = PlayerInput.new()
	_shift.start_host(_seat_ids())
	phase = Phase.RUNNING
	_deadline = 0
	_tick = 0
	var initial := Snapshot.encode(_shift.capture_frame())
	for peer in _guests():
		_start_remote.rpc_id(peer, _round, initial)
	started.emit()


func back_to_room(play_again := false) -> void:
	if not hosting or phase != Phase.RESULT:
		return
	phase = Phase.LOBBY
	_auto_start = play_again
	_prepare_if_full()


func local_seat() -> int:
	return seats.get(multiplayer.get_unique_id(), 0)


func block_input(blocked: bool) -> void:
	_input_blocked = blocked
	_wait_for_release = true
	if phase == Phase.RUNNING and blocked and not hosting and multiplayer.get_peers().has(HOST):
		_move_input.rpc_id(HOST, _round, _tick + 1, Vector2.ZERO)
		_tick += 1
		_send_use(false)


func _process(delta: float) -> void:
	if _deadline > 0 and Time.get_ticks_msec() >= _deadline:
		close("Room connection or level loading timed out.")
	elif phase == Phase.RUNNING and not hosting:
		_shift.interpolate_guest(delta)


func _physics_process(delta: float) -> void:
	if phase != Phase.RUNNING:
		return
	_tick += 1
	var input := _sample_local()
	if not hosting:
		if not multiplayer.get_peers().has(HOST):
			return
		if _tick % 2 == 0:
			_move_input.rpc_id(HOST, _round, _tick, input.direction)
		if input.use_pressed:
			_send_use(true)
		if not input.use_held:
			_send_use(false)
		return
	var all_inputs: Dictionary[int, CookInput] = {1: input}
	var now := Time.get_ticks_msec()
	for seat in _shift.active_seats():
		if seat != 1:
			all_inputs[seat] = _inputs[seat].consume(now)
	_shift.step_host(delta, all_inputs)
	if phase == Phase.RUNNING and _tick % 3 == 0:
		var snapshot := Snapshot.encode(_shift.capture_frame())
		for peer in _guests():
			_snapshot_remote.rpc_id(peer, _round, _tick, snapshot)


func _sample_local() -> CookInput:
	if _input_blocked:
		return CookInput.new()
	var input := _controls.sample(1, false)
	if _wait_for_release:
		_wait_for_release = input.use_held
		input.use_pressed = false
		input.use_held = false
	return input


func _send_use(down: bool) -> void:
	if down != _use_sent:
		_use_sent = down
		_use_input.rpc_id(HOST, _round, _tick * 2 + int(not down), down)


func _invite_ready(code: String) -> void:
	if phase == Phase.CONNECTING and hosting and public_room:
		invite = code
		changed.emit()


func _transport_failed(reason: String) -> void:
	if phase != Phase.CLOSED:
		close(reason)


func _transport_ready() -> void:
	if phase != Phase.CONNECTING:
		return
	_ready = true
	if hosting:
		_deadline = Time.get_ticks_msec() + LOAD_TIMEOUT if public_room else 0
		phase = Phase.LOBBY
		changed.emit()
	else:
		_join_room.rpc_id(HOST, VERSION)


func _prepare_if_full() -> void:
	_clear_round()
	phase = Phase.LOBBY
	capacity = seats.size() if _locked else capacity
	for peer in _guests():
		_room_remote.rpc_id(peer, capacity, seats, String(level_id), invite)
	if seats.size() == capacity and not level_id.is_empty():
		_round += 1
		if not _load_level(_round, level_id):
			close("This level cannot load the requested player seats.")
			return
		_loaded[HOST] = true
		for peer in _guests():
			_prepare_remote.rpc_id(peer, _round, String(level_id), _signature)
	elif public_room and not _locked:
		_deadline = Time.get_ticks_msec() + LOAD_TIMEOUT
	changed.emit()


func _load_level(round_id: int, id: StringName) -> bool:
	phase = Phase.LOADING
	_round = round_id
	_deadline = Time.get_ticks_msec() + LOAD_TIMEOUT
	if not _prepare_level.call(id, hosting) or not _shift.supports_seats(_seat_ids()):
		return false
	_signature = _shift.level_signature()
	return true


func _clear_round() -> void:
	_loaded.clear()
	_inputs.clear()
	_last_snapshot = -1
	_input_blocked = false
	_wait_for_release = true
	_use_sent = false
	_deadline = 0


func _complete_match() -> void:
	if phase != Phase.RUNNING:
		return
	phase = Phase.RESULT
	var snapshot := Snapshot.encode(_shift.capture_frame())
	for peer in _guests():
		_finish_remote.rpc_id(peer, _round, _tick, roster_changed, snapshot)
	_shift.complete_online(starting_players, roster_changed)
	finished.emit()


func _peer_left(peer: int) -> void:
	if phase == Phase.CLOSED:
		return
	if not hosting:
		if peer == HOST:
			close("The host left the room.")
		return
	if not seats.has(peer):
		return
	var seat := seats[peer]
	seats.erase(peer)
	if (phase == Phase.RUNNING or phase == Phase.RESULT or _locked) and seats.size() < 2:
		close("The team dropped below two players.")
		return
	if phase == Phase.RUNNING:
		roster_changed = true
		_inputs.erase(seat)
		_shift.remove_actor(seat)
		notice.emit("P%d left. The shift continues." % seat)
	elif phase == Phase.RESULT:
		notice.emit("P%d left the room." % seat)
	elif public_room and not _locked and _ready:
		close("A player left before the shift started. Create a new room.")
	elif phase != Phase.CONNECTING:
		_prepare_if_full()


func _seat_ids() -> Array[int]:
	var result: Array[int] = []
	result.assign(seats.values())
	result.sort()
	return result


func _guests() -> Array[int]:
	var peers: Array[int] = []
	var connected := multiplayer.get_peers()
	for peer in seats:
		if peer != HOST and connected.has(peer):
			peers.append(peer)
	return peers


func _remote_input(round_id: int) -> PlayerInput:
	if not hosting or phase != Phase.RUNNING or round_id != _round:
		return null
	var peer := multiplayer.get_remote_sender_id()
	return _inputs.get(seats.get(peer, 0))


@rpc("any_peer", "call_remote", "reliable")
func _join_room(version: int) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if hosting and phase == Phase.CONNECTING and _connection.is_public_ready():
		_transport_ready()
	if not hosting or not _ready or peer == HOST:
		return
	if seats.has(peer):
		return
	if version != VERSION or _locked or seats.size() >= capacity:
		var reason := "This room uses a different WeCook version." if version != VERSION else "The room is full or already started."
		_reject_remote.rpc_id(peer, reason)
		return
	for seat in range(2, capacity + 1):
		if seat not in seats.values():
			seats[peer] = seat
			break
	_prepare_if_full()


@rpc("authority", "call_remote", "reliable")
func _reject_remote(reason: String) -> void:
	if not hosting and phase != Phase.CLOSED:
		close(reason)


@rpc("authority", "call_remote", "reliable")
func _room_remote(players: int, members: Dictionary, id: String, code: String) -> void:
	if hosting or phase == Phase.CLOSED or phase == Phase.RUNNING:
		return
	_clear_round()
	_load_error = ""
	phase = Phase.LOBBY
	capacity = players
	seats.assign(members)
	level_id = StringName(id)
	invite = code
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _prepare_remote(round_id: int, id: String, signature: int) -> void:
	if hosting or phase != Phase.LOBBY or round_id <= _round:
		return
	var loaded := _load_level(round_id, StringName(id))
	var ok := loaded and _signature == signature
	_loaded_remote.rpc_id(HOST, round_id, ok)
	if ok:
		changed.emit()
	else:
		if loaded:
			push_warning("WeCook level %s has signature %d, expected %d." % [id, _signature, signature])
		else:
			push_warning("Could not load WeCook level %s for seats %s." % [id, _seat_ids()])
		# Keep the transport open so the host receives the load failure.
		_load_error = "Level content differs from the host, or the level could not load."
		notice.emit(_load_error)


@rpc("any_peer", "call_remote", "reliable")
func _loaded_remote(round_id: int, ok: bool) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if not hosting or phase != Phase.LOADING or round_id != _round or not seats.has(peer):
		return
	if not ok:
		for guest in _guests():
			_reject_remote.rpc_id(guest, "A player could not load the same level.")
		close("A player could not load the same level.")
		return
	_loaded[peer] = true
	if _auto_start and can_start():
		start_match()
	else:
		changed.emit()


@rpc("authority", "call_remote", "reliable")
func _start_remote(round_id: int, bytes: PackedByteArray) -> void:
	if hosting or phase != Phase.LOADING or round_id != _round:
		return
	starting_players = seats.size()
	if not _shift.start_guest(_seat_ids(), Snapshot.decode(bytes)):
		close("The initial kitchen state was invalid.")
		return
	_tick = 0
	_deadline = 0
	phase = Phase.RUNNING
	started.emit()


@rpc("any_peer", "call_remote", "unreliable")
func _move_input(round_id: int, sequence: int, direction: Vector2) -> void:
	var input := _remote_input(round_id)
	if input == null or sequence <= input.movement_sequence or not direction.is_finite():
		return
	input.direction = direction.limit_length()
	input.movement_sequence = sequence
	input.last_input = Time.get_ticks_msec()


@rpc("any_peer", "call_remote", "reliable")
func _use_input(round_id: int, sequence: int, down: bool) -> void:
	var input := _remote_input(round_id)
	if input == null or sequence <= input.use_sequence:
		return
	input.use_sequence = sequence
	input.last_input = Time.get_ticks_msec()
	input.pressed = input.pressed or (down and not input.held)
	input.held = down


@rpc("authority", "call_remote", "unreliable")
func _snapshot_remote(round_id: int, tick: int, bytes: PackedByteArray) -> void:
	if hosting or phase != Phase.RUNNING or round_id != _round or tick <= _last_snapshot:
		return
	var previous := _shift.active_seats().duplicate()
	if _shift.update_guest(Snapshot.decode(bytes)):
		_last_snapshot = tick
		for seat in previous:
			if seat not in _shift.active_seats():
				notice.emit("P%d left. The shift continues." % seat)


@rpc("authority", "call_remote", "reliable")
func _finish_remote(round_id: int, tick: int, changed_roster: bool, bytes: PackedByteArray) -> void:
	if hosting or phase != Phase.RUNNING or round_id != _round or tick <= _last_snapshot:
		return
	if not _shift.finish_guest(Snapshot.decode(bytes)):
		close("The final kitchen state was invalid.")
		return
	roster_changed = changed_roster
	phase = Phase.RESULT
	_shift.complete_online(starting_players, roster_changed)
	finished.emit()
