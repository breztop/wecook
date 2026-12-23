extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State
const Replica := preload("res://network/kitchen_sync.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://session_test1.cfg"
	game.level_02_record_path = "user://session_test2.cfg"
	game.campaign_path = ""
	root.add_child(game)
	_check(game.page.title.text == "wecook", "home title")
	var original_size := root.size
	root.size = Vector2i(1600, 720)
	await process_frame
	game.page.get_node("Briefing/Multiplayer").pressed.emit()
	_check(game.page is Game.Lobby and game.page.online, "online lobby")
	var lobby: Game.Lobby = game.page
	for width in [1600, 1280, 1600]:
		root.size = Vector2i(width, 720)
		await process_frame
		var card := lobby.get_node("Card").get_global_rect() as Rect2
		_check(is_equal_approx(card.get_center().x, width * 0.5), "lobby card centered")
		_check(card.encloses(lobby.tools.get_global_rect()), "clipboard tools stay inside card")
		_check(is_equal_approx(lobby.directory.position.x - card.end.x, 26), "room list clears card")
		_check(is_equal_approx(lobby.switch_mode.position.x - card.position.x, 650), "mode switch follows card")
	root.size = original_size
	await process_frame
	game.page.get_node("Card/Help").pressed.emit()
	_check(game.page.get_node("Instructions").visible, "room help opens on demand")
	game.page.get_node("Instructions").hide()
	game.page.switch_mode.pressed.emit()
	_check(not game.page.online, "LAN lobby")
	game.page.port.text = "65536"
	game.page.host.pressed.emit()
	_check(not game.lan.active, "invalid port")
	game.page.port.text = "27200"
	game.page.join.pressed.emit()
	_check(not game.lan.active, "invalid address")
	game.page.cancelled.emit()
	game._start_shift(true)
	var kitchen := game.kitchen
	kitchen.networked = true
	var state := kitchen.state
	var sync := Replica.new(kitchen)
	var plates := sync.stations.find(&"plates")
	state.slots[&"plates"].stack = 1
	kitchen.cooks[1].position = kitchen.stations[&"plates"].position+Vector3.LEFT
	kitchen.cooks[2].position = kitchen.stations[&"plates"].position+Vector3.LEFT
	_check(sync.use(1, plates, 0) == &"", "first plate request")
	_check(sync.use(2, plates, 0) == &"station_changed", "stale plate request")
	_check(state.clean_plates == 0 and state.held_item(2) == State.Item.EMPTY, "no duplicate plate")
	var hatch := sync.stations.find(&"hatch")
	_check(sync.use(2, hatch, 0) == &"out_of_range", "out of range")
	for id in [1, 2]:
		kitchen.cooks[id].position = kitchen.stations[&"hatch"].position+Vector3.LEFT
		state.hands[id] = State.Item.FISH_PLATE
	sync.use(2, hatch, 0)
	sync.use(1, hatch, 0)
	_check(state.score == 100 and state.clean_plates == 1 and state.held_item(1) == State.Item.FISH_PLATE, "serve once")
	kitchen.start_shift(true)
	sync.reset()
	kitchen.cooks[2].position = kitchen.stations[&"prep"].position+Vector3.FORWARD
	state.hands[2] = State.Item.FISH
	kitchen.flight.replica = true
	kitchen.focused[2] = &""
	var delayed := sync.snapshot(1, 1)
	_check(sync.apply(delayed, 1, 0) == 1 and kitchen.focused[2] == &"prep", "guest preview follows predicted position")
	var board := sync.stations.find(&"prep")
	var press := sync.use_payload(1, 1, true, &"")
	_check(sync.apply_use(2, press) == &"" and sync.holds.get(2) == &"prep", "host resolves missing predicted target")
	_check(state.held_item(2) == State.Item.EMPTY, "guest placed fish")
	kitchen.advance_work(0.6, sync.holds)
	kitchen.focused[1] = &"prep"
	var working := sync.snapshot(1, 1)
	kitchen.workers = 0
	_check(sync.apply(working, 1, 0) == 1, "working snapshot")
	var previous := kitchen.cooks[2].position
	kitchen.cooks[2].position = Vector3(0, 0, -1.10)
	kitchen.preview_guest_target()
	_check(kitchen.focused[2] == &"prep", "host work lock overrides guest preview")
	kitchen.cooks[2].position = previous
	kitchen.flight.replica = false
	_check(kitchen.cooks[2].work_time > 0 and kitchen.cooks[1].work_time < 0, "only the worker chops")
	_check(sync.apply_use(2, sync.use_payload(1, 2, false, &"")) == &"" and not sync.holds.has(2), "explicit release")
	kitchen.advance_work(0.8, sync.holds)
	_check(state.slots[&"prep"].item == State.Item.FISH, "release interrupts work")
	_check(sync.apply_use(2, press) == &"station_changed", "fallback checks stale revision")
	_check(sync.apply_use(2, press.slice(0, 16)) == &"invalid", "reject truncated press")
	_check(sync.apply_use(2, sync.use_payload(1, 3, true, sync.stations[board])) == &"", "resume prep")
	kitchen.advance_work(state.rules.chop_time - 0.5, sync.holds)
	_check(state.slots[&"prep"].item == State.Item.CUT_FISH, "hold resumes work")
	var snapshot := sync.snapshot(2, 4)
	kitchen.start_shift(true)
	_check(sync.apply(snapshot, 3, 0) == 0 and sync.apply(snapshot, 2, 5) == 5, "old snapshots ignored")
	_check(sync.apply(snapshot, 2, 3) == 4 and state.slots[&"prep"].item == State.Item.CUT_FISH, "snapshot round trip")
	for i in 3:
		state.orders.append(State.Ticket.new(state.rules.recipes[i % state.rules.recipes.size()], state.elapsed + 5))
	game._refresh_hud()
	await process_frame
	var hud := game.hud
	_check(hud.cards[3].visible and hud.cards[3].get_node("Remaining").text == tr("%ds") % 5, "four live cards")
	_check(hud.cards[3].get_global_rect().end.x < hud.top.get_global_rect().position.x, "four tickets fit")
	for i in 3:
		_check(not hud.cards[i].get_rect().intersects(hud.cards[i + 1].get_rect()), "ticket gap")
	_check(hud.orders.get_rect().end.y <= 110 and hud.bottom.position.y >= 630, "clear play area")
	_check(not hud.players[0].get_rect().intersects(hud.players[1].get_rect()), "separate players")
	_check(not hud.bottom.get_node("Feedback").get_rect().intersects(hud.players[0].get_rect()), "coach fit")
	_check(hud.top.get_rect().end.x <= hud.size.x and hud.bottom.get_rect().end.y <= hud.size.y, "viewport bounds")
	for i in 16:
		state.hands[1] = State.Item.SHRIMP
		_check(kitchen.flight.launch(1, Vector2.RIGHT), "launch at capacity")
	state.hands[1] = State.Item.FISH
	_check(not kitchen.flight.launch(1, Vector2.RIGHT) and state.held_item(1) == State.Item.FISH, "floor full")
	var full := sync.snapshot(2, 6)
	print("max load snapshot ", full.size())
	_check(full.size() <= 1200, "network budget")
	kitchen.flight.reset()
	_check(sync.apply(full, 2, 5) == 6 and kitchen.flight.food.parcels.size() == 16, "flight round trip")
	state.orders.clear()
	game._refresh_hud()
	_check(hud.empty.visible and not hud.cards[0].visible, "no orders")
	game._show_home()
	game._select_level(2)
	game._start_shift(true)
	var third := game.kitchen
	var large := Replica.new(third)
	third.state.hands[1] = State.Item.CUCUMBER_NORI
	third.state.slots[&"stove"].item = State.Item.POT_READY
	third.state.slots[&"stove"].timer = 5.5
	third.state.slots[&"drain"].stack = 1
	third.state.slots[&"plates"].stack = 0
	third.state.dirty_plates = 1
	third.state.hands[2] = State.Item.DIRTY_PLATES
	third.state.dirty_hands[2] = 1
	var packet := large.snapshot(3, 1)
	third.state.reset([1, 2])
	_check(large.apply(packet, 3, 0) == 1, "tea house snapshot")
	_check(third.state.held_item(1) == State.Item.CUCUMBER_NORI and third.state.drained_plates == 1 and
			third.state.slots[&"stove"].timer == 5.5 and third.state.slots[&"stove"].item == State.Item.POT_READY,
			"partial roll and hot pot replicated")
	_check(third.state.held_item(2) == State.Item.DIRTY_PLATES and third.state.dirty_hands.get(2) == 1,
			"dirty stack replicated")
	print("session checks: %d failures" % failures)
	quit(int(failures != 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
