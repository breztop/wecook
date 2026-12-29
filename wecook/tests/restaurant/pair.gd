extends SceneTree

# In-memory transport for the real game controllers. Each peer gets its own
# NLCommand codec and state. A three-frame delay in each direction gives 100ms RTT.
const Game = preload("res://modes/restaurant/game/game.tscn")
const Network = preload("res://addons/netlink/nodes/nl_network.gd")
const ScriptedPlay = preload("res://tests/restaurant/simulate.gd")
var host
var guest
var queue = []
var clock = 0
var sent = 0
var losses = 0
var errors = 0


func _init():
	run.call_deferred()


func peer(id):
	var game = Game.instantiate()
	if id == 2:
		var second = Network.new()
		root.add_child(second)
		game.link.net = second
	root.add_child(game)
	game.set_physics_process(false)
	game.link.active = true
	game.link.host = id == 1
	var bus = game.link.net.command()
	bus.is_host = id == 1
	bus.send_bytes = transmit.bind(id)
	return game


func transmit(packet, _target, reliable, id):
	sent += 1
	if not reliable and (sent * 37) % 100 < 3:
		losses += 1
		return
	queue.append([clock + 3, id, packet])


func step(ticks):
	for i in ticks:
		clock += 1
		while queue and queue.front()[0] <= clock:
			var p = queue.pop_front()
			var receiver = guest if p[1] == 1 else host
			receiver.link.net.command().on_packet(p[2], p[1], clock / 60.0)
		host._physics_process(1.0 / 60)
		guest._physics_process(1.0 / 60)


func check(ok, msg):
	if not ok:
		errors += 1
		printerr("FAIL: ", msg)


func run():
	root.size = Vector2i(1280, 720)
	host = peer(1)
	guest = peer(2)
	host.link.start_party({1:1, 2:2})
	step(25)
	check(host.playing and guest.playing, "handshake")
	for day in range(1, 4):
		if day > 1:
			host.command("advance")
			step(15)
			if day == 2:
				var prior = host.rules.s.stations.size()
				guest.command("buy", "counter")
				step(15)
				check(host.rules.s.stations.size() == prior + 1 and guest.rules.s.stations.size() == prior + 1, "guest purchase")
		host.command("advance")
		step(10)
		host.command("pause")
		step(10)
		check(guest.rules.s.paused, "pause")
		host.command("pause")
		step(10)
		for i in 600:
			if host.rules.s.phase != "open":
				break
			ScriptedPlay.play_step(host)
			step(1)
			if i % 25 == 0:
				await process_frame
		step(15)
		check(host.rules.s.phase == ("won" if day == 3 else "summary"), "end of day")
		check(guest.rules.s == host.rules.s, "day %d replicated" % day)
	check(guest.rules.s.money == 63 and guest.rules.s.served == 6, "final totals")
	host.command("restart")
	step(10)
	check(guest.rules.s.day == 1 and guest.rules.s.phase == "prep", "restart")
	guest.link.lost(1)
	await process_frame
	await process_frame
	check(not guest.playing and guest.ui.page == "hq", "disconnect")
	print("Two instances: ", sent, " packets, ", losses, " dropped, ", errors, " failures")
	host.link.close()
	host.queue_free()
	guest.queue_free()
	await process_frame
	quit(int(errors > 0))
