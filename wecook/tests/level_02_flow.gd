extends "res://tests/level_01_flow.gd"


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://first_%d.cfg" % Time.get_ticks_usec()
	game.level_02_record_path = "user://second_%d.cfg" % Time.get_ticks_usec()
	game.campaign_path = ""
	root.add_child(game)
	await _frames(3)
	game._show_map(true)
	game.page.park(1)
	game.page.get_node("Briefing/Practice").pressed.emit()
	kitchen = game.kitchen
	_check(game.hud.top.get_node("LevelBadge/Level").text == "02", "HUD level")
	_check(not game.hud.cards[0].get_node("Patience").visible, "untimed card")
	await _dish(0)
	await _wash_relay()
	_check(kitchen.state.phase == State.Phase.FINISHED, "second level practice")
	await _press(&"start_shift")
	for order in kitchen.state.rules.order_schedule:
		while kitchen.state.elapsed < order.x and kitchen.state.phase == State.Phase.RUNNING:
			await process_frame
		var served := kitchen.state.served
		await _dish(order.y)
		_check(kitchen.state.served == served + 1, "deliver %s" % str(order))
		print("served ", kitchen.state.served, " at ", kitchen.state.elapsed)
		if failures:
			break
		if kitchen.state.phase == State.Phase.RUNNING:
			await _wash_relay()
	_check(kitchen.state.phase == State.Phase.FINISHED and kitchen.state.stars() == 3, "second shift cleared")
	_check(game.records.score(false) == 890 and not FileAccess.file_exists(game.record_path), "isolated score")
	game.campaign.stars[0] = 1
	game.campaign.last = 1
	game._show_home()
	game.page.get_node("Briefing/Play").pressed.emit()
	game.page.get_node("Briefing/CoOp").pressed.emit()
	kitchen = game.kitchen
	_check(game.hud.players[1].visible, "two status panels")
	await _go(Vector2(2.6, 1.3), 2)
	await _go(Vector2(1.0, 1.56), 2)
	await _use(&"plates", 1, 2)
	_check(kitchen.state.held_item(2) == State.Item.PLATE, "relay P2 picks up plate")
	_check(game.hud.players[1].get_node("HeldItem").text == tr("Clean plate").to_upper(), "P2 HUD")
	if FileAccess.file_exists(game.level_02_record_path):
		DirAccess.remove_absolute(game.level_02_record_path)
	print("level 02 result: %d failures" % failures)
	quit(int(failures != 0))


func _dish(recipe: int) -> void:
	await _roast(recipe == 1, false)
	if recipe == 2:
		await _roast(true, true)
	await _go(Vector2(1.65, -1.34))
	await _go(Vector2(1.65, 1.34))
	await _go(Vector2(1, 1.56))
	await _use(&"plates")
	await _go(Vector2(1.65, 1.34))
	await _go(Vector2(1.65, -1.34))
	await _go(Vector2(1, -1.34))
	for burner in ([&"stove", &"aux_stove"] if recipe == 2 else [&"stove"]):
		if burner == &"aux_stove":
			await _go(Vector2(3.25, -1.34))
		for i in 260:
			if kitchen.state.slots[burner].item not in State.CHOPPED:
				break
			await process_frame
		await _use(burner)
	await _go(Vector2(5.3, -1.34))
	await _use(&"hatch")


func _roast(mushroom: bool, aux: bool) -> void:
	await _go(Vector2(-5.3, -1.34))
	if mushroom:
		await _go(Vector2(-5.3, 1.34))
	await _use(&"mushroom" if mushroom else &"pepper")
	await _go(Vector2(-3.25, -1.34))
	await _use(&"prep", 78)
	await _use(&"prep")
	await _go(Vector2(3.25 if aux else 1.0, -1.34))
	await _use(&"aux_stove" if aux else &"stove")


func _wash_relay() -> void:
	await _go(Vector2(3.25, -1.34))
	await _go(Vector2(3.25, 1.34))
	await _use(&"sink", 115)
	if kitchen.state.phase == State.Phase.FINISHED:
		return
	await _go(Vector2(3.25, -1.34))
