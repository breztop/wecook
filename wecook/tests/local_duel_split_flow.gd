extends "res://tests/level_01_flow.gd"
const Duel := preload("res://modes/local_duel/local_duel.gd")

func _run() -> void:
	ProjectSettings.set_setting("application/config/save_mode", "release")
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await process_frame
	var campaign_stars := game.campaign.stars.duplicate()
	game._discard_prepared_map()
	game._district = &"arena"
	game._show_map(false)
	await process_frame
	_check(game.page.get_node("Briefing/CoOp").visible and not game.page.get_node("Briefing/Practice").visible, "unified local duel entry")
	game.page.arena_duration = 600
	game.page.park(0)
	game.page.get_node("Briefing/CoOp").pressed.emit()
	await _frames(4)
	var duel := game.local_activity as Duel
	if duel == null:
		_check(false, "split arena loaded")
		quit(1)
		return
	var left := duel.kitchens[0]
	var right := duel.kitchens[1]
	_check(duel.split_screen and duel.level_index == 0 and duel.row.has_node("SplitDivider"), "Sashimi split layout")
	_check(not game.lan.active and left.get_world_3d() != right.get_world_3d(), "isolated offline worlds")
	_check(left.state != right.state and left.state.rules.order_schedule == right.state.rules.order_schedule, "same orders independent states")
	_check(left.state.rules.duration == 600 and right.state.rules.duration == 600 and left.state.rules.order_schedule.size() == Duel.Match.ticket_count(600), "selected 10-minute rules")
	_check(left.follow_actor == 1 and right.follow_actor == 1 and left._solo_camera_follow and right._solo_camera_follow, "two personal cameras")
	_check(left.camera != right.camera and is_equal_approx(left.zoom_index, right.zoom_index), "same zoom independent cameras")
	_check(left.cooks[1].cook_number == 1 and right.cooks[1].cook_number == 2, "each seat has its own chef")
	duel.countdown_ticks = 1
	await _frames(10)
	var a := left.cooks[1].position
	var b := right.cooks[1].position
	var cam_a := left.camera.position
	var cam_b := right.camera.position
	await _press(&"move_right", 24)
	await _frames(12)
	_check((left.cooks[1].position-a).length() > 0.15 and (right.cooks[1].position-b).length() < 0.05, "P1 independent movement")
	_check((left.camera.position-cam_a).length() > 0.08 and (right.camera.position-cam_b).length() < 0.08, "P1 personal camera only")
	a = left.cooks[1].position
	b = right.cooks[1].position
	cam_a = left.camera.position
	cam_b = right.camera.position
	await _press(&"move_left_p2", 24)
	await _frames(12)
	_check((right.cooks[1].position-b).length() > 0.15 and (left.cooks[1].position-a).length() < 0.08, "P2 independent movement")
	_check((right.camera.position-cam_b).length() > 0.08 and (left.camera.position-cam_a).length() < 0.08, "P2 personal camera only")
	# Use the unchanged campaign kitchen and actual recipe interaction.
	kitchen = left
	await _make_sushi(0)
	_check(left.state.served == 1 and left.state.score > 0, "P1 actual sashimi service")
	_check(right.state.served == 0 and right.state.score == 0, "P2 result isolated")
	duel._update_hud()
	_check(duel.served_labels[0].text == tr("Served %d") % 1 and duel.served_labels[1].text == tr("Served %d") % 0, "actual served counts displayed")
	_check(duel.lead_label.text == "P1  +%d" % left.state.score, "visible local lead")
	_check(absf(left.state.elapsed-right.state.elapsed) < 0.00001, "common clock")
	duel.toggle_pause()
	var elapsed := left.state.elapsed
	await _frames(5)
	_check(left.state.elapsed == elapsed and right.state.elapsed == elapsed, "pause both")
	duel.toggle_pause()
	duel.restart()
	_check(left.state.elapsed == 0 and right.state.elapsed == 0, "restart resets both sides")
	_check(duel.served_labels[0].text == tr("Served %d") % 0 and duel.served_labels[1].text == tr("Served %d") % 0 and duel.lead_label.text == tr("Tied"),"all progress resets for restart")
	_check(left.follow_actor == 1 and right.follow_actor == 1, "restart maintains independent follow")
	_check(game.campaign.stars == campaign_stars, "no campaign records")
	var left_ref: WeakRef = weakref(left)
	var right_ref: WeakRef = weakref(right)
	duel.back_requested.emit()
	await _frames(4)
	_check(game.local_activity == null and game.page is Game.MapPage, "return to arena")
	_check(left_ref.get_ref() == null and right_ref.get_ref() == null, "both viewport worlds released")
	print("Local split-screen flow: %d failures" % failures)
	game.queue_free()
	await _frames(3)
	quit(int(failures != 0))
