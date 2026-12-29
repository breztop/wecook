extends Node
signal loaded
signal started
signal failed(reason: String)
signal controls(direction: Vector2, work: bool)
signal requested(cmd: String, arg: String, round_id: int, station: int, rev: int)
signal state_received(frame: Array)
signal notice(message: String)
const VERSION = 7
enum Msg { LOAD = 181, READY, START, INPUT, ACTION, FRAME, BARRIER, NOTICE }
var active = false
var online = false
var host = false
var playing = false
signal departed(slot: int)
var capacity = 2
var local_slot = 0
var peers = {}
var ready_peers = {}
var inputs = {}
var sender_slot = 1
var baseline = {}
var base_id = -1
var deadline = 0
var closing = false
var last_input = -1
var last_frame = -1
var sequence = 0
var frame_id = 0
var net: Node


# The party owns the transport. Only assign kitchen slots for this visit.
func start_party(members: Dictionary):
	if not host or playing or members.size() not in [2,3,4]:
		return
	active = true
	host = true
	capacity = members.size()
	deadline = Time.get_ticks_msec() + 15000
	var slot := 1
	for peer in members:
		if peer != 1:
			peers[peer] = slot
			inputs[peer] = -1
			slot += 1
	loaded.emit()
	for peer in peers:
		net.command().send(Msg.LOAD, PackedByteArray([VERSION, capacity, peers[peer]]), peer)



func _ready():
	if not net:
		net = get_node("/root/NLNetwork")
	register(net.command())


func register(cmd):
	var authority = {"host_only": true}
	cmd.define(Msg.LOAD, "load", load_game, authority)
	cmd.define(Msg.READY, "ready", ready_guest)
	cmd.define(Msg.START, "start", start_guest, authority)
	cmd.define(Msg.INPUT, "input", receive_input, {"reliable": false, "per_second": 70})
	cmd.define(Msg.ACTION, "action", action, {"per_second": 30})
	cmd.define(Msg.FRAME, "frame", receive, {"host_only": true, "reliable": false})
	cmd.define(Msg.BARRIER, "barrier", receive, authority)
	cmd.define(Msg.NOTICE, "notice", feedback, authority)


func _process(_delta):
	if active and deadline > 0 and Time.get_ticks_msec() > deadline:
		fail("连接超时，请检查地址和网络")


func load_game(_sender, data):
	if (
		active
		and not host
		and not playing
		and data.size() == 3
		and data[0] == VERSION
		and data[1] in [2, 3, 4]
		and data[2] > 0
		and data[2] < data[1]
	):
		capacity = data[1]
		local_slot = data[2]
		loaded.emit()
		net.command().send_to_host(Msg.READY)


func ready_guest(sender, _data):
	if host and peers.has(sender) and not playing:
		ready_peers[sender] = true
		if ready_peers.size() == capacity - 1:
			for peer in peers:
				net.command().send(Msg.START, PackedByteArray(), peer)
			start_game()


func start_guest(_sender, _data):
	if active and not host and not playing:
		start_game()


func start_game():
	deadline = 0
	playing = true
	started.emit()


func send_input(dir: Vector2, work: bool):
	sequence += 1
	net.command().send_to_host(Msg.INPUT, var_to_bytes([sequence, dir, work]))


func receive_input(sender, data):
	if not playing or not host or not peers.has(sender) or data.size() > 100:
		return
	var args = bytes_to_var(data)
	if (
		args is Array
		and args.size() == 3
		and args[0] is int
		and args[0] > inputs[sender]
		and args[1] is Vector2
		and args[1].is_finite()
		and args[2] is bool
	):
		inputs[sender] = args[0]
		sender_slot = peers[sender]
		controls.emit(args[1].limit_length(), args[2])


func request(cmd, arg, round_id, station, rev):
	net.command().send_to_host(Msg.ACTION, var_to_bytes([cmd, arg, round_id, station, rev]))


func action(sender, data):
	if not playing or not host or not peers.has(sender) or data.size() > 256:
		return
	var a = bytes_to_var(data)
	if (
		a is Array
		and a.size() == 5
		and a[0] is String
		and a[1] is String
		and a[2] is int
		and a[3] is int
		and a[4] is int
	):
		if (
			a[0]
			in [
				"use",
				"rotate",
				"buy",
				"dash",
				"filter",
				"sell",
				"upgrade",
				"copy",
				"discount",
				"theme",
				"hold",
				"refresh"
			]
		):
			sender_slot = peers[sender]
			requested.emit(a[0], a[1], a[2], a[3], a[4])


func reply(message: String):
	var peer = peers.find_key(sender_slot)
	if peer != null:
		net.command().send(Msg.NOTICE, message.to_utf8_buffer(), peer)


func feedback(_sender, data):
	if playing and not host:
		notice.emit(data.get_string_from_utf8())


static func encode(frame: Array) -> PackedByteArray:
	return var_to_bytes(frame).compress(FileAccess.COMPRESSION_DEFLATE)


# Deltas always reference the latest reliable checkpoint, never another
# unreliable frame. A missed packet therefore cannot corrupt later state.
func publish(state: Dictionary, motion: Array, reliable: bool):
	frame_id += 1
	var payload = state
	if reliable or baseline.is_empty() or frame_id - base_id >= 40:
		reliable = true
		base_id = frame_id
		baseline = state.duplicate(true)
	else:
		payload = {}
		for key in state:
			if state[key] != baseline.get(key):
				if key in ["guests", "stations"] and state[key].size() == baseline[key].size():
					var changed = {}
					for i in state[key].size():
						if state[key][i] != baseline[key][i]:
							changed[i] = state[key][i]
					payload[key] = changed
				else:
					payload[key] = state[key]
	for peer in peers:
		net.command().send(
			Msg.BARRIER if reliable else Msg.FRAME,
			encode([frame_id, payload, motion, inputs[peer], base_id]),
			peer
		)


func receive(_sender, data: PackedByteArray):
	if host or not playing or data.size() > 32768:
		return
	var frame = bytes_to_var(data.decompress_dynamic(131072, FileAccess.COMPRESSION_DEFLATE))
	if (
		frame is Array
		and frame.size() in [4, 5]
		and frame[0] is int
		and frame[0] > last_frame
		and frame[1] is Dictionary
		and frame[2] is Array
	):
		if frame.size() == 5:
			if frame[0] == frame[4]:
				base_id = frame[0]
				baseline = frame[1].duplicate(true)
			elif frame[4] == base_id and not baseline.is_empty():
				var state = baseline.duplicate(true)
				for key in frame[1]:
					var value = frame[1][key]
					if key in ["guests", "stations"] and value is Dictionary:
						for i in value:
							state[key][i] = value[i]
					else:
						state[key] = value
				frame[1] = state
			else:
				return
		last_frame = frame[0]
		state_received.emit(frame)


func lost(peer: int):
	if host and peers.has(peer) and capacity > 2 and playing and peers.size() > 1:
		var slot = peers[peer]
		peers.erase(peer)
		inputs.erase(peer)
		departed.emit(slot)
	elif (host and peers.has(peer)) or (not host and peer == 1):
		fail("队友已离开房间")


func fail(reason: String):
	if active and not closing:
		closing = true
		finish.call_deferred(reason)


func finish(reason):
	if closing:
		close()
		failed.emit(reason)


func close():
	active = false
	closing = false
	playing = false
	peers.clear()
	ready_peers.clear()
	inputs.clear()
	local_slot = 0
	baseline = {}
	base_id = -1
	deadline = 0
