extends "res://tests/model_flow.gd"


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
		for i in 3:
			state.orders.append(State.Ticket.new(state.rules.recipes[i%state.rules.recipes.size()], 5.0 + i))
		game._refresh_hud()
		await create_timer(0.18).timeout
		_check_controls(game.hud)
		var cards := game.hud.cards
		for i in 4:
			_check(cards[i].visible and cards[i].position.y == 0, "visible order")
			if i:
				_check(not cards[i - 1].get_global_rect().intersects(cards[i].get_global_rect()), "order gap")
		for station in game.kitchen.stations.values():
			var pos := game.kitchen.camera.unproject_position(station.item_view.global_position)
			_check(Rect2(0, 100, root.get_visible_rect().size.x, root.get_visible_rect().size.y-188).has_point(pos), "station remains clear")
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
