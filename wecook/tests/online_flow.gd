extends SceneTree

const Game := preload("res://game/game.gd")
const Session := Game.OnlineSession
const Kitchen := Game.Kitchen
const State := Kitchen.State
const GAME := preload("res://game/game.tscn")

var game: Game
var online: Session
var player_count := 2
var close_reason := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4 or args[0] not in ["host", "guest"]:
		_fail("Usage: -- host|guest players port instance [public] [invite]")
		return
	var host := args[0] == "host"
	player_count = int(args[1])
	var port := int(args[2])
	var public_room := args.size() > 4 and args[4] == "public"
	var address := args[5] if public_room and args.size() > 5 else "127.0.0.1"
	var mismatch := OS.get_environment("WECOOK_TEST_MISMATCH") == "1"
	game = GAME.instantiate()
	game.record_prefix = "test_online_%d_%s_" % [port, args[3]]
	for definition in game.level_definitions:
		definition.rules = definition.rules.duplicate()
		definition.rules.order_schedule.assign([Vector2i(0, 0)])
		definition.rules.minimum_deliveries = 1
		definition.rules.star_scores = Vector3i(30, 60, 100)
		if mismatch and not host:
			definition.rules.chop_time += 0.25
		var path := game.record_path_for(definition.id)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	root.add_child(game)
	online = game.online
	online.closed.connect(func(reason: String) -> void: close_reason = reason)
	online.changed.connect(_print_invite)
	game._enter_online()
	online.open(host, public_room, player_count, address, port)
	if mismatch:
		await _expect_level_rejection(host)
	elif host:
		await _host()
	else:
		await _guest()


func _expect_level_rejection(host: bool) -> void:
	if not await _until(func() -> bool: return online.phase == Session.Phase.CLOSED and not close_reason.is_empty(),
			"incompatible level returns to the connection screen"):
		return
	var expected := "could not load the same level" if host else "Level content differs"
	if not close_reason.contains(expected) or game.kitchen != null:
		_fail("The failed level did not report a compatibility error and unload.")
		return
	_pass()


func _host() -> void:
	if not await _until(online.can_start, "all players load the first kitchen"):
		return
	online.start_match()
	var spawn: Vector3 = game.kitchen.cooks[2].global_position
	if not await _until(func() -> bool: return game.kitchen.cooks[2].global_position.distance_to(spawn) > 0.3,
			"guest movement drives the authoritative player"):
		return
	game._pause()
	var elapsed := game.kitchen.state.elapsed
	await create_timer(0.25).timeout
	if game.kitchen.state.elapsed <= elapsed:
		_fail("the personal menu paused the shift")
		return
	game._resume()
	if not await _contest_last_plate():
		return
	_set_guest_dish()
	if not await _check_result(player_count, true):
		return
	await create_timer(0.35).timeout
	online.back_to_room()
	online.select_level(&"level_02")
	if not await _until(online.can_start, "all players load the second kitchen"):
		return
	online.start_match()
	if player_count > 2:
		game.kitchen.state.clean_plates -= 1
		game.kitchen.state.hands[player_count] = State.Item.PLATE
		if not await _until(func() -> bool: return game.kitchen.actor_ids.size() == player_count - 1,
				"a guest can leave without ending the shift"):
			return
		if game.kitchen.state.clean_plates != game.kitchen.level_rules.plate_stock:
			_fail("the departing player's plate did not return to the rack")
			return
	_set_guest_dish()
	if not await _check_result(player_count, player_count == 2):
		return
	await create_timer(0.35).timeout
	online.back_to_room(true)
	if not await _until(_running, "playing again starts after the remaining team reloads"):
		return
	if game.kitchen.state.score != 0:
		_fail("a rematch carried over the previous score")
		return
	await create_timer(0.35).timeout
	online.close("Host finished the test.")
	_pass()


func _guest() -> void:
	if not await _until(_running, "the host starts the first kitchen"):
		return
	var seat := online.local_seat()
	if seat not in game.kitchen.actor_ids or game.kitchen.actor_ids.size() != player_count:
		_fail("the first snapshot has the wrong players")
		return
	if seat == 2:
		if not _check_snapshot_boundary():
			return
		Input.action_press(&"move_left")
		await create_timer(0.5).timeout
		Input.action_release(&"move_left")
		if not await _until(func() -> bool: return game.kitchen.focused.get(2) == &"plates",
				"guest can reach the shared plate rack"):
			return
		await _tap_use()
		if not await _serve():
			return
	if not await _check_result(player_count, true):
		return
	if not await _until(func() -> bool: return _running() and online.level_id == &"level_02",
			"the host switches the game to the second kitchen"):
		return
	if player_count > 2 and seat == player_count:
		if not await _until(func() -> bool: return game.kitchen.state.held_item(seat) == State.Item.PLATE,
				"the future departing guest receives a plate"):
			return
		online.close()
		_pass()
		return
	if seat == 2 and not await _serve():
		return
	if not await _check_result(player_count, player_count == 2):
		return
	if not await _until(_running, "the host starts the rematch"):
		return
	if not await _until(func() -> bool: return online.phase == Session.Phase.CLOSED and not close_reason.is_empty(),
			"host departure returns guests to the online entry"):
		return
	_pass()


func _check_snapshot_boundary() -> bool:
	var kitchen := game.kitchen
	var ids := Session.Shift.Replication.station_ids(kitchen)
	var frame := Session.Shift.Replication.capture(kitchen, ids)
	var bytes := Session.Snapshot.encode(frame)
	var decoded := Session.Snapshot.decode(bytes)
	if decoded == null or Session.Snapshot.encode(decoded) != bytes:
		_fail("a valid snapshot did not round-trip")
		return false
	if Session.Snapshot.decode(var_to_bytes([false])) != null:
		_fail("the codec accepted an unexpected payload")
		return false
	var previous_score := kitchen.state.score
	decoded.counters[0] += 500
	decoded.station_items[0] = 255
	if game._shift.update_guest(decoded) or kitchen.state.score != previous_score:
		_fail("an invalid station changed the guest's kitchen")
		return false
	return true


func _set_guest_dish() -> void:
	var kitchen := game.kitchen
	var hatch: Kitchen.Station = kitchen.stations[&"hatch"]
	kitchen.cooks[2].global_position = hatch.global_position + Vector3(0, 0.025, 1.06)
	kitchen.state.clean_plates -= 1
	kitchen.state.hands[2] = State.Item.PLATED_PEPPER


func _contest_last_plate() -> bool:
	var kitchen := game.kitchen
	var rack: Kitchen.Station = kitchen.stations[&"plates"]
	var edge := rack.global_position + Vector3(0, 0.025, -1.06)
	kitchen.cooks[1].global_position = edge + Vector3(-0.42, 0, 0)
	kitchen.cooks[2].global_position = edge + Vector3(0.42, 0, 0)
	kitchen.state.clean_plates -= 1
	kitchen.state.slots[&"side_counter"].item = State.Item.PLATE
	if not await _until(func() -> bool: return kitchen.focused.get(1) == &"plates",
			"host can reach the shared plate rack"):
		return false
	await _tap_use()
	await create_timer(0.65).timeout
	var host_has_plate := kitchen.state.held_item(1) == State.Item.PLATE
	var guest_has_plate := kitchen.state.held_item(2) == State.Item.PLATE
	if host_has_plate == guest_has_plate or kitchen.state.clean_plates != 0:
		_fail("two players contested one plate without a single winner")
		return false
	kitchen.state.hands[1] = State.Item.EMPTY
	kitchen.state.hands[2] = State.Item.EMPTY
	kitchen.state.slots[&"side_counter"].item = State.Item.EMPTY
	kitchen.state.clean_plates = kitchen.level_rules.plate_stock
	return true


func _serve() -> bool:
	var can_serve := func() -> bool:
		return (
			game.kitchen.state.held_item(2) == State.Item.PLATED_PEPPER
			and game.kitchen.focused.get(2) == &"hatch"
		)
	if not await _until(can_serve, "guest receives the plated dish and hatch focus"):
		return false
	await _tap_use()
	return true


func _tap_use() -> void:
	Input.action_press(&"use_station")
	await physics_frame
	await process_frame
	Input.action_release(&"use_station")


func _running() -> bool:
	return online.phase == Session.Phase.RUNNING


func _check_result(players: int, should_save: bool) -> bool:
	if not await _until(func() -> bool: return online.phase == Session.Phase.RESULT, "host and guests show the result"):
		return false
	var state := game.kitchen.state
	if state.served != 1 or state.score != 100 or state.stars() != 3 or not state.orders.is_empty():
		_fail("unexpected order, score or stars in the result")
		return false
	if state.clean_plates + state.dirty_plates != state.rules.plate_stock:
		_fail("plate total changed")
		return false
	if game.records.online_score(players) != (100 if should_save else 0) or game.records.score(true) != 0:
		_fail("the online record did not follow mode and roster rules")
		return false
	return true


func _print_invite() -> void:
	if not online.invite.is_empty() and online.hosting:
		print("INVITE ", online.invite)


func _until(predicate: Callable, description: String) -> bool:
	var deadline := Time.get_ticks_msec() + 12000
	while not predicate.call():
		if Time.get_ticks_msec() >= deadline:
			_fail("%s (phase %d, level %s, reason %s)" % [description, online.phase, online.level_id, close_reason])
			return false
		await process_frame
	return true


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _pass() -> void:
	print("online flow passed")
	quit()
