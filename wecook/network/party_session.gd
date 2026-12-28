extends Node

## A two-peer party outlives its modes. Only close() releases NetLink.
const Modes := preload("res://modes/mode_catalog.gd")
const Mode := Modes.Mode
const RoomLog := preload("res://network/room_log.gd")
const VERSION := 27
# Preserve all protocol 27 IDs. MODE retains the original 1v1 command number.
enum Message { HELLO = 101, LOAD, READY, START, UPDATE, BARRIER, USE, REJECT, ACTION, MAP, DRIVE, GATE, SIDES, MODE, SWITCH }
enum Switch { OFFER, ACCEPT, REJECT, COMMIT, CANCEL }
signal mode_leaving
signal mode_entered(mode: Mode)
signal switch_failed(target: StringName)
signal disconnected(message: String)

var room_log := RoomLog.new()
var online := false
var relay_test := false
var active := false
var hosting := false
var guest := 0
var level := 0
var epoch := 0
var mode: Mode
var mode_id := Modes.DEFAULT
var can_enter: Callable
var _deadline := 0
var _closing := false
var _close_reason := "leave"
var _offered: Mode
var _proposal := 0
var _generation := 0
var _switch_deadline := 0
@onready var net := get_node("/root/NLNetwork")


func bind_party(commands: NLCommand) -> void:
	commands.define(Message.MODE, "mode", _mode_peer)
	commands.define(Message.SWITCH, "switch", _switch_peer)
	commands.define(Message.HELLO, "hello", _hello)
	commands.define(Message.REJECT, "reject", _rejected, {"host_only": true})
	net.session_started.connect(_connected)
	net.coop_state_changed.connect(_room_state)
	net.peer_left.connect(_lost)
	net.peer_timed_out.connect(_timed_out)
	net.session_failed.connect(_connection_failed)


func _activate(next: Mode) -> void:
	mode = next
	mode_id = mode.id
	mode.session = self
	mode_entered.emit(mode)


func _hello_bytes() -> PackedByteArray:
	return PackedByteArray([VERSION]) + mode.hello_suffix


func _candidate(id: StringName) -> Mode:
	var next := Modes.create(id)
	if next and can_enter.is_valid() and not can_enter.call(next):
		return null
	return next


func _begin(host: bool, internet: bool, selected: int, initial: StringName) -> bool:
	if active:
		return false
	var next := _candidate(initial)
	if not next:
		disconnected.emit("Level configuration error.")
		return false
	online = internet
	hosting = host
	level = selected
	active = true
	room_log.begin(host, online, VERSION)
	_activate(next)
	return true


func open_room(host: bool, url: String, code: String, password: String, selected: int, initial := Modes.DEFAULT) -> void:
	if not _begin(host, true, selected, initial):
		return
	_deadline = Time.get_ticks_msec() + (610000 if host else 35000)
	var options := {"signal_url": url, "game": mode.directory, "version": VERSION,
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


func open(host: bool, address: String, port: int, selected: int, initial := Modes.DEFAULT) -> void:
	if not _begin(host, false, selected, initial):
		return
	_deadline = 0 if host else Time.get_ticks_msec() + 12000
	var error: String = net.host(&"enet", port, 1) if host else net.join(address, port, &"enet")
	if not error.is_empty():
		fail(tr("Cannot open port %d. Check the address and port.") % port)


func _process(_delta: float) -> void:
	if hosting and _offered and Time.get_ticks_msec() > _switch_deadline:
		_send_switch(Switch.CANCEL)
		_cancel_switch()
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
	mode.host_enter()


func _rejected(sender: int, data: PackedByteArray) -> void:
	if sender == 1 and not hosting:
		var full := data == PackedByteArray([1])
		fail("Room is full." if full else "Incompatible wecook version.", "full" if full else "version")


func send_mode(data: PackedByteArray) -> void:
	if active and not _closing and guest:
		if _generation:
			data = PackedInt32Array([_generation]).to_byte_array() + data
		net.command().send(Message.MODE, data, guest if hosting else 1)


func _mode_peer(sender: int, data: PackedByteArray) -> void:
	if not active or _closing or sender != (guest if hosting else 1):
		return
	if _generation:
		if data.size() < 4 or data.decode_s32(0) != _generation:
			return
		data = data.slice(4)
	mode.receive(sender, data)


func switch_pending() -> bool:
	return _offered != null


func wait_for_peer(waiting := true) -> void:
	_deadline = Time.get_ticks_msec() + 12000 if waiting else 0


# No scene is removed until both peers have resolved the same mode/version.
# An older host or guest can keep playing its original protocol-27 mode.
func switch_mode(target: StringName) -> bool:
	if not active or not hosting or not guest or _closing or _offered or target == mode_id or not mode.can_switch():
		return false
	var next := _candidate(target)
	if not next:
		return false
	_offered = next
	_proposal += 1
	_switch_deadline = Time.get_ticks_msec() + 5000
	if not _send_switch(Switch.OFFER):
		_cancel_switch()
		return false
	return true


func _send_switch(stage: Switch) -> bool:
	var packet := PackedInt32Array([stage, _proposal]).to_byte_array()
	if stage == Switch.OFFER:
		packet.append_array(PackedInt32Array([_offered.version]).to_byte_array())
		packet.append_array(String(_offered.id).to_utf8_buffer())
	return net.command().send(Message.SWITCH, packet, guest if hosting else 1)


func _switch_peer(sender: int, data: PackedByteArray) -> void:
	if not active or _closing or not guest or sender != (guest if hosting else 1) or data.size() < 8:
		return
	var stage := data.decode_s32(0)
	var serial := data.decode_s32(4)
	if not hosting and stage == Switch.OFFER:
		if _offered or serial <= _proposal or data.size() <= 12 or data.size() > 12 + Modes.MAX_ID_BYTES:
			return
		_proposal = serial
		var target := StringName(data.slice(12).get_string_from_utf8())
		var next := _candidate(target)
		if not next or next.version != data.decode_s32(8) or target == mode_id or not mode.can_switch():
			_send_switch(Switch.REJECT)
			switch_failed.emit(target)
			return
		_offered = next
		if not _send_switch(Switch.ACCEPT):
			_cancel_switch()
		return
	if not _offered or data.size() != 8 or serial != _proposal:
		return
	if hosting:
		if stage == Switch.REJECT:
			_cancel_switch()
		elif stage == Switch.ACCEPT:
			if mode.can_switch() and _send_switch(Switch.COMMIT):
				_commit_switch()
			else:
				_send_switch(Switch.CANCEL)
				_cancel_switch()
	elif stage == Switch.COMMIT:
		_commit_switch()
	elif stage == Switch.CANCEL:
		_cancel_switch()


func _cancel_switch() -> void:
	var target := _offered.id
	_offered = null
	switch_failed.emit(target)


func _commit_switch() -> void:
	var next := _offered
	_offered = null
	_generation = _proposal
	# Keep IDs monotonic across mode changes to fence off late gameplay packets.
	epoch += 1
	_clear_activity()
	mode_leaving.emit()
	mode.exit()
	level = 0
	wait_for_peer()
	_activate(next)
	room_log.event("mode", {"modeId": mode_id, "generation": _generation})
	if hosting:
		mode.host_enter()


func _clear_activity() -> void:
	pass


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
	elif guest:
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
		_disconnect.call_deferred(mode.disconnect_reason(reason))


func _disconnect(reason: String) -> void:
	if _closing:
		close()
		disconnected.emit(reason)


func close() -> void:
	if not active:
		return
	active = false
	_clear_activity()
	mode.exit()
	mode = null
	_offered = null
	_proposal = 0
	_generation = 0
	_closing = false
	_deadline = 0
	guest = 0
	epoch = 0
	room_log.end(_close_reason)
	_close_reason = "leave"
	net.leave()
