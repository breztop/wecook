extends "res://tests/level_01_flow.gd"
const Match := preload("res://modes/versus/versus_match.gd")


func _run() -> void:
	ProjectSettings.set_setting("application/config/save_mode", "test")
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	var watchdog := create_timer(60)
	watchdog.timeout.connect(func(): push_error("Solo duel timed out"); quit(1))
	await process_frame
	var original_rules := game.level_rules
	var stars := game.campaign.stars.duplicate()
	var scores := game.campaign.scores.duplicate()
	var index := game._level_index
	game._show_map(true)
	game._travel(&"arena")
	while game._district != &"arena" or game._flying or game._preparing:
		await process_frame
	var map := game.page as Game.MapPage
	assert(map.testing and map.get_node("Briefing/Solo").visible)
	assert(not map.get_node("Briefing/CoOp").visible)
	map.get_node("Briefing/Solo").pressed.emit()
	assert(game._local_duel and not game.lan.active and game.kitchen.actor_ids == [1])
	assert(game.kitchen.state.rules.duration == Match.DURATION)
	assert(game.kitchen.state.rules.order_schedule == Match.rules_for(original_rules).order_schedule)
	assert(game.kitchen.state.rules.order_schedule.size() == Match.TICKETS)
	assert(not game.kitchen.state.practice)
	assert(game.kitchen.state.elapsed < 1 and game.hud.bottom.get_node("ScoreBadge/Hit").visible == false)
	game._pause()
	assert(game.page is Game.PauseMenu and game.kitchen.shift_paused)
	game._resume()
	assert(game.page == null and not game.kitchen.shift_paused)
	kitchen = game.kitchen
	await _make_sushi(0)
	assert(kitchen.state.served == 1 and kitchen.state.score == 100 and failures == 0)
	game.kitchen.advance_work(Match.DURATION - kitchen.state.elapsed, {})
	assert(game.page is Game.ShiftResult and game.kitchen.state.elapsed == Match.DURATION)
	assert(game.campaign.stars == stars and game.campaign.scores == scores and game._level_index == index)
	assert(game.lan.match_log.performance == null)
	game.page.get_node("Dialog/Primary").pressed.emit()
	assert(game.kitchen.state.elapsed == 0 and game.kitchen.actor_ids == [1])
	game._pause()
	game.page.get_node("Dialog/Leave").pressed.emit()
	var prompt := game.page.get_child(game.page.get_child_count() - 1) as Game.Prompt
	prompt.confirmed.emit()
	assert(game.page is Game.MapPage and game.page.testing and game.page.district == &"arena")
	assert(game.kitchen == null and not game._local_duel)
	game._show_map(false)
	assert(game.page.get_node("Briefing/CoOp").visible and not game.page.get_node("Briefing/Solo").visible)
	assert(game.page.get_node("Briefing/CoOp").text == tr("Multiplayer"))
	ProjectSettings.set_setting("application/config/save_mode", "release")
	game._show_map(true)
	assert(game.page.get_node("Briefing/CoOp").visible and not game.page.get_node("Briefing/Solo").visible)
	print("Solo duel OK: solo selectable-duration timetable and one actual service, pause/resume, score isolation, restart/exit, original multiplayer entry and release gating.")
	quit()
