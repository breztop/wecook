extends "res://tests/level_01_flow.gd"

const Duel := preload("res://modes/versus/mode.gd")
var host := false
var peer := 0
var transport: MultiplayerPeer
var original: PackedInt32Array


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	var online := "--online" in args
	game = load("res://game/game.tscn").instantiate()
	game.lan.relay_test = "--relay" in args
	game.campaign_path = ""
	root.add_child(game)
	create_timer(50).timeout.connect(func(): push_error("Party timed out"); quit(1))
	if not host:
		await create_timer(2.5 if online else 0.8).timeout
	else:
		game.campaign.stars[0] = 2
		game.campaign.scores[0] = 640
	game._open_lobby()
	var lobby: Game.Lobby = game.page
	lobby.set_online(online)
	lobby.address.text = args[1] if online else "127.0.0.1"
	lobby.port.text = args[2] if online else args[1]
	(lobby.host if host else lobby.join).pressed.emit()
	var lan := game.lan
	await lan.map_entered
	peer = lan.guest
	transport = lan.net.multiplayer.multiplayer_peer
	original = lan.campaign.data()
	_check(peer > 1 and lan.campaign.scores[0] == 640, "party and campaign negotiated")
	_check(not lan.switch_mode(&"adventure") and not lan.switch_mode(&"missing"), "invalid destination")
	var map := game.page
	var rules := game.level_rules
	if host:
		await create_timer(0.3).timeout
		_check(lan.switch_mode(&"versus"), "offer sent for guest validation")
	else:
		_check(not lan.switch_mode(&"versus"), "guest cannot switch the party")
		game.level_rules = null
	var rejected: StringName = await lan.switch_failed
	game.level_rules = rules
	_check(rejected == &"versus" and not lan.switch_pending(), "guest rejects unavailable level")
	_check(lan.on_map and game.page == map, "rejected switch preserves map")
	_check_party(&"adventure")
	for visit in 2:
		if host:
			await create_timer(0.3).timeout
			lan.select_kitchen(0)
		await lan.started
		_check_party(&"adventure")
		_check(lan.players.size() == 2 and game.kitchen.co_op, "co-op binds both cooks")
		_check(not lan.switch_mode(&"versus"), "live co-op is protected")
		var old_epoch := lan.epoch
		var old_use := lan.replica.use_payload(old_epoch, 1, false, &"")
		if host:
			await create_timer(0.35).timeout
			if visit == 0:
				lan.back_to_map()
			else:
				game.kitchen.state._finish_shift()
				game.kitchen._on_shift_finished()
		elif visit == 0:
			await lan.map_entered
		else:
			await lan.finished
		if visit == 1:
			_check(game.page is Game.ShiftResult, "switch directly from co-op results")
		if host:
			await create_timer(0.3).timeout
			_check(lan.switch_mode(&"versus"), "host starts switch")
			_check(not lan.switch_mode(&"versus"), "single pending switch")
		await lan.mode_entered
		var duel := lan.mode as Duel
		await duel.room_opened
		_check_party(&"versus")
		_check(lan.players.size() == 1 and not game.kitchen.co_op, "private kitchens replace shared one")
		_check(duel.seats == 0 and duel.opponent_score == 0, "fresh ready state")
		game.page.ready_button.pressed.emit()
		await lan.started
		_check(lan.epoch > old_epoch, "monotonic round id")
		_check(not lan.switch_mode(&"adventure"), "live duel is protected")
		if host:
			_check(lan._on_use(peer, old_use) == &"old_round", "old co-op action rejected")
			await create_timer(0.3).timeout
			duel.forfeit()
		else:
			await lan.finished
		_check(duel.round_data.winner() == 2, "duel finished")
		if host:
			await create_timer(0.25).timeout
			_check(lan.switch_mode(&"adventure"), "return with same party")
		await lan.map_entered
		await _frames(3)
		_check_party(&"adventure")
		_check(game.page is Game.MapPage and game.kitchen == null and lan.players.is_empty(), "map restored")
		_check(duel.session == null and not is_instance_valid(duel.background), "previous mode detached")
		print("PARTY round trip ", visit + 1, " peer=", peer, " epoch=", lan.epoch)
	if host:
		await create_timer(0.3).timeout
		_check(lan.switch_mode(&"versus"), "open waiting room again")
	await lan.mode_entered
	var waiting := lan.mode as Duel
	await waiting.room_opened
	if host:
		game.page.ready_button.pressed.emit()
		_check(waiting.seats == 1 and lan.switch_mode(&"adventure"), "switch from partially ready room")
	await lan.map_entered
	_check_party(&"adventure")
	await create_timer(0.3).timeout
	game._show_home()
	await _frames(3)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


func _check_party(id: StringName) -> void:
	var lan := game.lan
	_check(lan.active and lan.mode_id == id and lan.guest == peer, "same peer in %s" % id)
	_check(lan.net.multiplayer.multiplayer_peer == transport, "same transport in %s" % id)
	_check(lan.campaign.data() == original, "campaign preserved in %s" % id)
