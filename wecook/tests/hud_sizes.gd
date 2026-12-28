extends "res://tests/ui_test_base.gd"


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_layout_1.cfg"
	game.level_02_record_path = "user://test_layout_2.cfg"
	game.campaign_path = ""
	root.add_child(game)
	game._show_map()
	for index in Game.Catalog.NAMES.size():
		game._select_level(index)
		game._start_shift(true)
		var state := game.kitchen.state
		for i in range(state.orders.size(), game.hud.LIMIT):
			state.orders.append(State.Ticket.new(state.rules.recipes[i%state.rules.recipes.size()], 20.0 + i))
		game._refresh_hud()
		await create_timer(0.18).timeout
		_check_controls(game.hud)
		var badge := game.hud.bottom.get_node("TimeBadge")
		var clock_rect: Rect2 = badge.get_global_rect()
		var icon: Rect2 = badge.get_node("Clock").get_global_rect()
		var digits: Rect2 = badge.get_node("Time").get_global_rect()
		_check(icon.merge(digits).get_center().distance_to(clock_rect.get_center()) < 1, "centered timer")
		_check(badge.get_node("Time").scale == Vector2.ONE, "normal timer inherits badge scale")
		if index == 0:
			var point := game.hud.bottom.get_node("ScoreBadge").get_global_rect().get_center() as Vector2
			_click(point)
			# Current release uses the score panel, not the retired goal bubble.
			_check(is_instance_valid(game.score_panel) and game.page == game.score_panel, "score click opens scores")
			_check(not game.kitchen.shift_paused, "scores do not pause this shift")
			await process_frame
			if is_instance_valid(game.score_panel):
				_check(game.score_panel.state_text.text.contains(str(state.rules.star_scores.x)), "score panel shows goals")
				for button in game.score_panel.find_children("*", "Button", true, false):
					if button.text == "Close":
						_click(button.get_global_rect().get_center())
						break
			_check(game.page == null, "close score panel returns to shift")
			var center := digits.get_center()
			var view := game._presenter.hud_view(state, game.kitchen.focused, false, true)
			view.elapsed = 0.5
			view.clock_urgent = true
			view.clock = "00:14"
			game.hud.display(view, index)
			_check(center.distance_to(badge.get_node("Time").get_global_rect().get_center()) < 1, "pulse stays centered")
		var cards := game.hud.cards
		for i in 4:
			_check(cards[i].visible and cards[i].position.y == 0, "visible order")
			if i:
				_check(not cards[i - 1].get_global_rect().intersects(cards[i].get_global_rect()), "order gap")
		for station in game.kitchen.stations.values():
			if not station.is_visible_in_tree():
				continue
			var pos := game.kitchen.camera.unproject_position(station.item_view.global_position)
			_check(Rect2(0, 100, root.get_visible_rect().size.x, root.get_visible_rect().size.y-188).has_point(pos), "station remains clear %d %s %s" % [index + 1, station.name, pos])
		if "--touch" in OS.get_cmdline_user_args():
			var score: Rect2 = game.hud.bottom.get_node("ScoreBadge").get_global_rect()
			var clock: Rect2 = game.hud.bottom.get_node("TimeBadge").get_global_rect()
			_check(not cards[3].get_global_rect().intersects(score), "mobile tickets clear score")
			_check(not score.intersects(clock), "mobile score clear clock")
			_check(not clock.intersects(game.hud.top.get_node("Pause").get_global_rect()), "mobile clock clear pause")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			print("HUD ", frame.get_size())
			var path := "res://../build/hud_%d_%d.png" % [frame.get_width(), index + 1]
			_check(frame.save_png(ProjectSettings.globalize_path(path)) == OK, "write HUD")
		game._show_home()
		game._show_map()
	print("HUD checks: %d failures" % errors)
	quit(int(errors != 0))
