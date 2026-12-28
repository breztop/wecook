extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Network = preload("res://addons/netlink/nodes/nl_network.gd")
var peers = {}
var queue = []
var clock = 0
var errors = 0


func _init():
	run.call_deferred()


func transmit(data, target, reliable, sender):
	# Drop every seventh ephemeral packet, including frames for different peers.
	if reliable or (clock + target) % 7:
		queue.append([clock + 3, sender, target, data])


func step(count):
	for i in count:
		clock += 1
		while queue and queue[0][0] <= clock:
			var p = queue.pop_front()
			if peers.has(p[2]):
				peers[p[2]].link.net.command().on_packet(p[3], p[1], clock / 60.0)
		for game in peers.values():
			game._physics_process(1. / 60)


func check(condition, message):
	if not condition:
		errors += 1
		printerr(message)


func run():
	var ids = [1, 15, 83, 21]
	for id in ids:
		var game = Game.instantiate()
		if id != 1:
			var transport = Network.new()
			root.add_child(transport)
			game.link.net = transport
		root.add_child(game)
		game.store = preload("res://modes/restaurant/game/store.gd").new("user://roster-tests/")
		game.set_physics_process(false)
		game.link.active = true
		game.link.host = id == 1
		game.link.capacity = 4
		game.link.net.command().is_host = id == 1
		game.link.net.command().send_bytes = transmit.bind(id)
		peers[id] = game
	var host = peers[1]
	host.choice = {"mode": "career", "family": 3, "layout": 2, "theme": 6, "seed": 222}
	host.link.start_party({1:1, 15:2, 83:3, 21:4})
	step(30)
	for i in 4:
		var peer = peers[ids[i]]
		check(peer.playing and peer.link.local_slot == i, "P%d handshake" % i)
		check(peer.rules.s == host.rules.s and peer.rules.s.family == 3, "initial snapshot")
	peers[21].command("buy", "counter")
	step(20)
	check(host.rules.s.money == 65, "fourth player buy")
	host.command("advance")
	step(45)
	for id in ids.slice(1):
		var peer = peers[id]
		check(
			(
				peer.rules.s.phase == "open"
				and peer.rules.s.money == 65
				and peer.rules.s.guests.size() == 1
			),
			"day transition"
		)
	host.rules.s.hands[2] = "plate"
	host.rules.s.stock -= 1
	host.link.lost(83)
	peers[83].queue_free()
	peers.erase(83)
	step(15)
	check(
		host.playing and peers[21].rules.s.offline == [2] and peers[21].rules.s.stock == 6,
		"leave repair"
	)
	check(peers[21].link.local_slot == 3, "slot stability")
	for peer in peers.values():
		peer.link.close()
		peer.queue_free()
	await process_frame
	print("Four peers: ", errors, " failures")
	quit(int(errors > 0))
