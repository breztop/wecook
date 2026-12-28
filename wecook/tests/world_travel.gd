extends SceneTree


func _initialize():
	run.call_deferred()


func run():
	var game = load("res://game/game.tscn").instantiate()
	root.add_child(game)
	game._show_map()
	var baseline = game.campaign.data()
	var count = 20 if "--stress" in OS.get_cmdline_user_args() else 3
	for i in count:
		var id = [&"restaurant", &"arena", &"adventure"][i%3]
		game._travel(id)
		var frames = 0
		while game._preparing:
			await process_frame
		while game._flying and frames < 260:
			frames += 1
			await process_frame
		if game.page.district != id or game._flying or game.campaign.data() != baseline:
			push_error("Wrong destination or lost progress")
			quit(1)
			return
		if id == &"restaurant":
			game.page.park(3)
			game.page._enter()
			var restaurant = game.page.get_child(0)
			restaurant.command("campaign")
			await process_frame
			restaurant.command("leave")
			await process_frame
			if game.page.selected != 3:
				quit(1)
				return
		print("Travel ",id," frames ",frames," nodes ",get_node_count()," memory ",OS.get_static_memory_usage())
	game._show_home()
	await process_frame
	await process_frame
	quit(0)
