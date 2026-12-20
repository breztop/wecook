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
	game.page.get_node("Briefing/Multiplayer").pressed.emit()
	_check(game.page is Game.Lobby and game.page.online, "online lobby")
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
	state.clean_plates = 1
	kitchen.cooks[1].position = Vector3(2.1, 0, 1.35)
	kitchen.cooks[2].position = Vector3(2.85, 0, 1.35)
	_check(sync.use(1, plates, 0) == &"", "first plate request")
	_check(sync.use(2, plates, 0) == &"station_changed", "stale plate request")
	_check(state.clean_plates == 0 and state.held_item(2) == State.Item.EMPTY, "no duplicate plate")
	var hatch := sync.stations.find(&"hatch")
	_check(sync.use(2, hatch, 0) == &"out_of_range", "out of range")
	for id in [1, 2]:
		kitchen.cooks[id].position = Vector3(4.3 + 0.55 * id, 0, -0.8)
		state.hands[id] = State.Item.PLATED_PEPPER
	sync.use(2, hatch, 0)
	sync.use(1, hatch, 0)
	_check(state.score == 100 and state.dirty_plates == 1 and state.held_item(1) == State.Item.PLATED_PEPPER, "serve once")
	kitchen.start_shift(true)
	sync.reset()
	kitchen.cooks[2].position = Vector3(-2.92, 0, -1.12)
	state.hands[2] = State.Item.PEPPER
	kitchen.flight.replica = true
	kitchen.focused[2] = &""
	var delayed := sync.snapshot(1, 1)
	_check(sync.apply(delayed, 1, 0) == 1 and kitchen.focused[2] == &"prep", "guest preview follows predicted position")
	var board := sync.stations.find(&"prep")
	var press := sync.use_payload(1, 1, true, &"")
	_check(sync.apply_use(2, press) == &"" and sync.holds.get(2) == &"prep", "host resolves missing predicted target")
	_check(state.held_item(2) == State.Item.EMPTY, "guest placed pepper")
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
	_check(state.slots[&"prep"].item == State.Item.PEPPER, "release interrupts work")
	_check(sync.apply_use(2, press) == &"station_changed", "fallback checks stale revision")
	_check(sync.apply_use(2, press.slice(0, 16)) == &"invalid", "reject truncated press")
	_check(sync.apply_use(2, sync.use_payload(1, 3, true, sync.stations[board])) == &"", "resume prep")
	kitchen.advance_work(0.8, sync.holds)
	_check(state.slots[&"prep"].item == State.Item.CUT_PEPPER, "hold resumes work")
	var snapshot := sync.snapshot(2, 4)
	kitchen.start_shift(true)
	_check(sync.apply(snapshot, 3, 0) == 0 and sync.apply(snapshot, 2, 5) == 5, "old snapshots ignored")
	_check(sync.apply(snapshot, 2, 3) == 4 and state.slots[&"prep"].item == State.Item.CUT_PEPPER, "snapshot round trip")
	for i in 3:
		state.orders.append(State.Ticket.new(state.rules.recipes[i], state.elapsed + 5))
	game._refresh_hud()
	await process_frame
	var hud := game.hud
	_check(hud.cards[3].visible and hud.cards[3].get_node("Remaining").text == tr("%ds") % 5, "four live cards")
	_check(hud.cards[3].get_global_rect().end.x < hud.top.get_global_rect().position.x, "four tickets fit")
	for i in 3:
		_check(not hud.cards[i].get_rect().intersects(hud.cards[i + 1].get_rect()), "ticket gap")
	_check(hud.orders.get_global_rect().end.y <= 110 and hud.bottom.position.y >= 630, "clear play area")
	_check(not hud.players[0].get_rect().intersects(hud.players[1].get_rect()), "separate players")
	_check(not hud.bottom.get_node("Feedback").get_rect().intersects(hud.players[0].get_rect()), "coach fit")
	_check(hud.top.get_rect().end.x <= hud.size.x and hud.bottom.get_rect().end.y <= hud.size.y, "viewport bounds")
	for i in 16:
		state.hands[1] = State.Item.MUSHROOM
		_check(kitchen.flight.launch(1, Vector2.RIGHT), "launch at capacity")
	state.hands[1] = State.Item.PEPPER
	_check(not kitchen.flight.launch(1, Vector2.RIGHT) and state.held_item(1) == State.Item.PEPPER, "floor full")
	var full := sync.snapshot(2, 6)
	print("max load snapshot ", full.size())
	_check(full.size() <= 1200, "network budget")
	kitchen.flight.reset()
	_check(sync.apply(full, 2, 5) == 6 and kitchen.flight.food.parcels.size() == 16, "flight round trip")
	state.orders.clear()
	game._refresh_hud()
	_check(hud.empty.visible and not hud.cards[0].visible, "no orders")
	print("session checks: %d failures" % failures)
	quit(int(failures != 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
