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
		link.register(bus)

	func transfer(data, _target, reliable):
		sent += 1
		if not reliable and sent % 12 == 0:
			lost += 1
			return
		other.bus.on_packet(data, id, sent * .1)
		if reliable:
			other.bus.on_packet(data, id, sent * .1)


var host = Net.new()
var guest = Net.new()
var a = Pipe.new()
var b = Pipe.new()
var rules = Rules.new(2)
var replica = {}
var failures = 0
var started = 0
var moves = 0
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
	host.controls.connect(func(_dir, _work): moves += 1)
	guest.state_received.connect(func(frame): replica = frame[1])
	guest.notice.connect(func(_msg): notices += 1)
	host.start_party({1:1, 2:2})
	check(started == 2 and host.playing and guest.playing, "LOAD READY START")
	rules.advance([Vector2i.ZERO])
	for i in 45:
		guest.send_input(Vector2.RIGHT, false)
		host.publish(rules.s, [], false)
	check(moves > 35 and moves < 45 and replica.phase == "open", "lossy updates")
	for station in [0, 1, 2, 3]:
		guest.request("use", "", rules.s.round, station, 0)
	rules.tick(4.2)
	for station in [1, 3, 6, 3, 3]:
		guest.request("use", "", rules.s.round, station, 0)
	host.publish(rules.s, [], true)
	check(
		notices == 9 and replica.hands[1] == "burger" and replica.stock == 3,
		"command deduplication"
	)
	check(replica.stations[1].cell == Vector2i(-3, -4), "grid coordinates")
	check(ClassDB.class_exists("WebRTCPeerConnectionExtension"), "WebRTC extension API")
	print(
		"NetLink protocol: ",
		moves,
		" moves, ",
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
	b.bus.send_bytes = Callable()
	host.free()
	guest.free()
	a.free()
	b.free()
	quit(int(failures > 0))


func act(cmd, _arg, _epoch, id, _rev):
	if cmd == "use":
		host.reply(rules.use(1, id))
