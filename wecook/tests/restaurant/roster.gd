extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Network = preload("res://addons/netlink/nodes/nl_network.gd")
var peers = {}
var queue = []
var clock = 0
var errors = 0
var checks = 0
const Map = preload("res://modes/restaurant/levels/corner.gd")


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
	checks += 1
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
	host.work_target[2] = 0
	host.clean_time[2] = {"cell":Vector2i.ZERO,"time":.4}
	host.wash_lock[2] = 1
	host.pending_use[2] = Time.get_ticks_msec() + 10000
	host.room.chefs[2].position = Map.world(Vector2i(-5,0))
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
		var ghost = peer.room.chefs[2]
		check(not ghost.visible and ghost.collision_layer == 0, "departed avatar removed on every peer")
		check(Map.grid(ghost.position) not in peer.room.player_cells(peer.rules.s), "departed avatar does not reserve a cell")
		check(peer.room.chefs[3].visible and peer.room.chefs[3].collision_layer == 2, "remaining seat remains physical")
	check(not host.work_target.has(2) and not host.clean_time.has(2) and host.wash_lock[2] == -1 and host.pending_use[2] == 0, "departure clears held controls")
	var old_state = host.rules.s.duplicate(true)
	host.departed(2)
	host.act(2,"buy","counter")
	host.act(2,"dash","")
	check(old_state == host.rules.s and host.room.chefs[2].dash_left == 0, "duplicate leave and late action cannot change state")
	# A player leaving before opening must not block furniture placement.
	var local = Game.instantiate()
	var local_transport = Network.new()
	root.add_child(local_transport)
	local.link.net = local_transport
	root.add_child(local)
	local.set_physics_process(false)
	local.begin(3,{"mode":"quick","chapter":1})
	var ls = local.rules.s
	var free = Vector2i(-5,0)
	local.room.chefs[2].position = Map.world(free)
	local.room.chefs[0].position = Map.world(Vector2i(-4,0))
	local.room.chefs[1].position = Map.world(Vector2i(4,0))
	check(free in local.room.occupied_by_chefs(ls), "active chef blocks placement")
	local.departed(2)
	local.room.draw(ls,0.0)
	check(free not in local.room.occupied_by_chefs(ls), "departure releases placement footprint")
	var counter = -1
	for i in ls.stations.size():
		if ls.stations[i].kind == "counter":
			counter = i
			break
	check(counter >= 0, "existing shared counter")
	local.rules.arrange(0,counter,ls.stations[counter].cell,false,local.room.occupied_by_chefs(ls))
	check(local.rules.arrange(0,counter,free,false,local.room.occupied_by_chefs(ls)) == "已放置", "same vacant cell accepts real furniture placement")
	check(local.rules.advance(local.room.player_cells(ls)) == "开始营业", "offline slot cannot block restaurant opening")
	local.begin(3,{"mode":"quick","chapter":1})
	check(local.room.chefs[2].visible and local.room.chefs[2].collision_layer == 2 and local.rules.s.offline.is_empty(), "new game restores real seat")
	local.queue_free()
	local_transport.queue_free()
	for peer in peers.values():
		peer.link.close()
		peer.queue_free()
	await process_frame
	print("Four peers: ",checks," checks, ", errors, " failures")
	quit(int(errors > 0))
