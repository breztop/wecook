extends Node
signal loaded
signal started
signal failed(reason: String)
signal requested(cmd: String, arg: String, round_id: int, station: int, rev: int)
signal state_received(frame: Array)
signal notice(message: String)
const VERSION = 10
const Cooking := preload("res://modes/restaurant/rules/cooking.gd")
const SnapshotPacket := preload("res://network/snapshot_packet.gd")
enum Msg { LOAD = 181, READY, START, ACTION = 185, FRAME, BARRIER, NOTICE }
var active = false
var online = false
var host = false
var playing = false
signal departed(slot: int)
var capacity = 2
var local_slot = 0
var peers = {}
var ready_peers = {}
var sender_slot = 1
var baseline = {}
var base_id = -1
var deadline = 0
var closing = false
var last_frame = -1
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
	cmd.define_action(Msg.ACTION, "restaurant_action", action, 30)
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


func request(cmd, arg, round_id, station, rev):
	net.command().request_action(Msg.ACTION, var_to_bytes([cmd, arg, round_id, station, rev]))


# Use the same authority queue, request IDs, replay protection and rate limits
# as cooperative mode. Restaurant-specific commands retain their own payload.
func action(sender, data) -> StringName:
	if not playing or not host or not peers.has(sender):
		return &"inactive"
	if data.size() > 256:
		return &"invalid"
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
				"release_use",
				"rotate",
				"throw_food",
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
			return &""
	return &"invalid"


func reply(message: String):
	var peer = peers.find_key(sender_slot)
	if peer != null:
		net.command().send(Msg.NOTICE, message.to_utf8_buffer(), peer)


func feedback(_sender, data):
	if playing and not host:
		notice.emit(data.get_string_from_utf8())


static func encode(frame: Array) -> PackedByteArray:
	return SnapshotPacket.encode(frame)


# Deltas always reference the latest reliable checkpoint, never another
# unreliable frame. A missed packet therefore cannot corrupt later state.
func publish(state: Dictionary, motion: Array, reliable: bool, kitchen):
	state = kitchen.wire_state(state)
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
			encode([frame_id, payload, motion, base_id]),
			peer
		)


func receive(_sender, data: PackedByteArray):
	if host or not playing or _sender != 1:
		return
	var frame := SnapshotPacket.decode(data, 32768, 131072, 4)
	if frame.is_empty() or not frame[0] is int or frame[0] <= last_frame \
			or not frame[1] is Dictionary or not frame[2] is Array \
			or not frame[3] is int:
		return
	var checkpoint: bool = frame[0] == frame[3]
	if checkpoint:
		pass
	elif frame[3] == base_id and not baseline.is_empty():
		var state = baseline.duplicate(true)
		for key in frame[1]:
			var value = frame[1][key]
			if key in ["guests", "stations"] and value is Dictionary:
				if not state.get(key) is Array:
					return
				for i in value:
					if not i is int or i < 0 or i >= state[key].size():
						return
					state[key][i] = value[i]
			else:
				state[key] = value
		frame[1] = state
	else:
		return
	var decoded := Cooking.from_wire(frame[1])
	if decoded.is_empty() or frame[2].size() != decoded.players: return
	for pose in frame[2]:
		if not pose is Array or pose.size() != 2 or not pose[0] is float or not is_finite(pose[0]) or not pose[1] is bool: return
	if checkpoint:
		base_id = frame[0]
		baseline = frame[1].duplicate(true)
	frame[1] = decoded
	last_frame = frame[0]
	state_received.emit(frame)


func lost(peer: int):
	if host and peers.has(peer) and capacity > 2 and playing and peers.size() > 1:
		var slot = peers[peer]
		peers.erase(peer)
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
	local_slot = 0
	baseline = {}
	base_id = -1
	last_frame = -1
	frame_id = 0
	deadline = 0
