extends "res://tests/level_01_flow.gd"

const Catalog := preload("res://levels/catalog.gd")


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_prefix = "user://test_campaign_%d_" % Time.get_ticks_usec()
	game.campaign_path = ""
	root.add_child(game)
	game._show_map(true)
	for index in Catalog.NAMES.size():
		game.page.park(index)
		_check(game.page.selected == index and game.page.valid, "select %d" % (index + 1))
		game.page.get_node("Briefing/Practice").pressed.emit()
		_check(game.kitchen.state.practice and game.kitchen.stations.size() == 10, "practice layout")
		game._show_home()
		game._show_map(true)
	var start := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			start = clampi(arg.trim_prefix("--from=").to_int() - 1, 2, 9)
	game.page.park(start)
	game.page.get_node("Briefing/Solo").pressed.emit()
	for index in range(start, Catalog.NAMES.size()):
		kitchen = game.kitchen
		var state := kitchen.state
		var rules := state.rules
		_check(game._level_index == index and game.records.score(false) == 0, "separate scores")
		_check(kitchen.scene_file_path == Catalog.folder(index) + "kitchen.tscn", "selected kitchen")
		_check(game.hud.top.get_node("LevelBadge/Level").text == "%02d" % (index + 1), "HUD number")
		await _frames(3)
		for ticket in rules.order_schedule:
			while state.elapsed < ticket.x and state.phase == State.Phase.RUNNING:
				await process_frame
			if state.phase == State.Phase.FINISHED:
				break
			var first := &"mushroom" if ticket.y == 1 else &"pepper"
			await _roast(first, &"stove")
			if ticket.y == 2:
				await _roast(&"mushroom", &"aux_stove")
			await _visit(&"plates")
			for stove in ([&"stove", &"aux_stove"] if ticket.y == 2 else [&"stove"]):
				await _approach(stove)
				while state.slots[stove].item in State.CHOPPED and state.phase == State.Phase.RUNNING:
					await process_frame
				await _use(stove)
			await _visit(&"hatch")
			_check(state.held_item(1) == State.Item.EMPTY, "level %d ticket %s at %.1f held %d burnt %d missed %d" % [
				index + 1, ticket, state.elapsed, state.held_item(1), state.food_burned, state.missed])
			if failures:
				quit(1)
				return
			if state.phase == State.Phase.RUNNING:
				await _visit(&"sink", ceili(rules.wash_time * 60) + 3)
		print("Level ", index + 1, " served ", state.served, " score ", state.score, " time ", state.elapsed)
		_check(state.phase == State.Phase.FINISHED and state.served == rules.order_schedule.size() and state.stars() == 3, "three stars")
		if failures:
			quit(1)
			return
		game.page.get_node("Dialog/Secondary").pressed.emit()
		if index < 9:
			game._show_map(true)
			game.page.park(index+1)
			game.page.get_node("Briefing/Solo").pressed.emit()
		DirAccess.remove_absolute(game.record_prefix + "%02d.cfg" % (index + 1))
	print("campaign checks: %d failures" % failures)
	quit(int(failures != 0))


func _roast(ingredient: StringName, stove: StringName) -> void:
	await _visit(ingredient)
	await _visit(&"prep", ceili(kitchen.state.rules.chop_time * 60) + 3)
	await _use(&"prep")
	await _visit(stove)


func _visit(id: StringName, frames := 1) -> void:
	await _approach(id)
	await _use(id, frames)


func _approach(id: StringName) -> void:
	var at := kitchen.stations[id].position
	var cook := kitchen.cooks[1]
	var side := signf(cook.position.z) if absf(cook.position.z) > 0.5 else -1.0
	var target := side if at.z == 0 else signf(at.z)
	await _go(Vector2(cook.position.x, side * 1.4))
	if side != target:
		var crossing := 1.65
		if cook.position.x < -1 and at.x < -1:
			crossing = -4.15
		elif cook.position.x > 2 and at.x > 2:
			crossing = 4.15
		await _go(Vector2(crossing, target * 1.4), 1, true)
	await _go(Vector2(at.x, target * (1.08 if at.z == 0 else 1.56)), 1, true)
