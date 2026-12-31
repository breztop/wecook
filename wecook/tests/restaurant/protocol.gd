extends SceneTree
const Net = preload("res://modes/restaurant/network/network_session.gd")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")


class Pipe:
	extends Node
	var bus = NLCommand.new()
	var other
	var id: int
	var sent = 0
	var lost = 0

	func command():
		return bus

	func attach(link, target, peer: int):
		link.net = self
		link.active = true
		link.host = peer == 1
		id = peer
		other = target
		bus.is_host = link.host
		bus.send_bytes = transfer
		bus.request_bytes = transfer_request
		bus.result_bytes = transfer_result
		link.register(bus)

	func transfer(data, _target, reliable):
		sent += 1
		if not reliable and sent % 12 == 0:
			lost += 1
			return
		other.bus.on_packet(data, id, sent * .1)
		if reliable:
			other.bus.on_packet(data, id, sent * .1)

	func transfer_request(data):
		other.bus.receive_request(data, id)
		# Simulate duplicate delivery before the authority's next tick.
		other.bus.receive_request(data, id)

	func transfer_result(data, _target):
		other.bus.receive_result(data)


var host = Net.new()
var guest = Net.new()
var a = Pipe.new()
var b = Pipe.new()
var rules = Rules.new(2)
var replica = {}
var receiver := Rules.Cooking.new()
var failures = 0
var started = 0
var frames = 0
var motion := [[-1.0,false],[-1.0,false]]
var notices = 0


func check(ok, title):
	if not ok:
		printerr("FAIL: ", title)
		failures += 1


func _init():
	a.attach(host, b, 1)
	b.attach(guest, a, 2)
	host.started.connect(func(): started += 1)
	guest.started.connect(func(): started += 1)
	host.requested.connect(act)
	guest.state_received.connect(func(frame): replica = receiver.restore_wire(frame[1]); frames += 1)
	guest.notice.connect(func(_msg): notices += 1)
	host.start_party({1:1, 2:2})
	check(started == 2 and host.playing and guest.playing, "LOAD READY START")
	rules.advance([Vector2i.ZERO])
	for i in 45:
		host.publish(rules.s,motion,false,rules.kitchen)
	check(frames > 35 and frames < 45 and replica.phase == "open", "lossy updates")
	var old_frame: int = guest.last_frame
	var old_base: int = guest.base_id
	var next_frame := old_frame + 1
	var old_replica = replica.duplicate(true)
	guest.receive(1, Net.encode([next_frame, {"stations": {9999: {}}}, motion, old_base]))
	guest.receive(1, Net.encode([next_frame, {}, motion, 0, old_base]))
	guest.receive(1, Net.encode([next_frame, {}, motion, old_base+1]))
	guest.receive(99, Net.encode([next_frame, {}, motion, old_base]))
	check(guest.last_frame == old_frame and replica == old_replica,
		"invalid index, old format, missing baseline and sender rejected")
	# Protocol exercise follows the actual first lesson, not obsolete burger
	# station IDs. Duplicated reliable frames must not repeat a take/place.
	var leaf := station("lettuce")
	var board := station("board")
	var rack := station("rack")
	for id in [leaf,board]:
		guest.request("use", "", rules.s.round, id, 0)
		a.bus.process_requests(100.0)
	rules.workers[1]=board
	rules.tick(Rules.Menu.rules(2).chop_time+.01)
	rules.workers[1]=-1
	for id in [rack,board]:
		guest.request("use", "", rules.s.round, id, 0)
		a.bus.process_requests(100.0)
	host.publish(rules.s,motion,true,rules.kitchen)
	check(
		notices == 4 and replica.hands[1] == Rules.Menu.key(Rules.Menu.I.SALAD_DISH) and replica.stock == 3,
		"command deduplication"
	)
	var rejected: Array[StringName] = []
	b.bus.action_resolved.connect(func(_id,reason): rejected.append(reason))
	b.bus.request_action(Net.Msg.ACTION, var_to_bytes(["unknown", "", 0, 0, 0]))
	b.bus.request_action(Net.Msg.ACTION, var_to_bytes(["use", 1, 0, board, 0]))
	a.bus.process_requests(101.0)
	check(rejected == [&"invalid", &"invalid"] and notices == 4, "invalid command and payload rejected")
	var spoof := NLBitWriter.new()
	spoof.write_varint(Net.Msg.ACTION)
	spoof.write_varint(200)
	spoof.write_blob(var_to_bytes(["use", "", rules.s.round, rack, 0]))
	a.bus.receive_request(spoof.to_bytes(), 99)
	a.bus.process_requests(101.0)
	check(notices == 4, "nonmember cannot execute authority action")
	check(replica.stations[board].cell == rules.s.stations[board].cell, "grid coordinates")
	var sink := station("sink")
	check(Rules.Map.blocks(replica.stations[sink])==Rules.Map.blocks(rules.s.stations[sink]),"shared sink footprint")
	check(ClassDB.class_exists("WebRTCPeerConnectionExtension"), "WebRTC extension API")
	print(
		"NetLink protocol: ",
		frames,
		" frames, ",
		notices,
		" actions, ",
		a.lost + b.lost,
		" dropped, ",
		failures,
		" failures"
	)
	a.other = null
	b.other = null
	a.bus.send_bytes = Callable()
	a.bus.request_bytes = Callable()
	a.bus.result_bytes = Callable()
	b.bus.send_bytes = Callable()
	b.bus.request_bytes = Callable()
	b.bus.result_bytes = Callable()
	host.free()
	guest.free()
	a.free()
	b.free()
	quit(int(failures > 0))


func station(kind: String) -> int:
	return rules.s.stations.find_custom(func(m):return m.kind==kind)


func act(cmd, _arg, _epoch, id, _rev):
	if cmd == "use":
		host.reply(rules.use(1, id))
