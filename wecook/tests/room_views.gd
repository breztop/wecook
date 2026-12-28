extends SceneTree

const Game := preload("res://game/game.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	for width in [1600, 1280, 960]:
		root.size = Vector2i(width, 720)
		await process_frame
		await process_frame
		var screen := root.get_visible_rect()
		_check(is_equal_approx(screen.size.aspect(), width / 720.0), "expanded viewport")
		game._options(false)
		await process_frame
		_check(absf(game.page.box.get_global_rect().get_center().x - screen.get_center().x) < 2, "settings center")
		game._show_home()
		for i in Game.Catalog.NAMES.size():
			game._select_level(i)
			game._start_solo()
			var room := game.kitchen
			await process_frame
			_check(room.follow_actor == 1 and room._solo_camera_follow, "solo follow")
			room.set_view(0)
			for station in room.stations.values():
				# Phased kitchens park inactive fixtures outside the playable map.
				if not station.is_visible_in_tree():
					continue
				var at := room.camera.unproject_position(station.item_view.global_position)
				_check(screen.grow(-32).has_point(at), "station %s at %s" % [station.station_id, at])
			await _capture("room", i)
			_check_slider(room, 0, i)
			room.set_view(1)
			_check_slider(room, 1, i)
			if is_instance_valid(game.touch):
				game.touch.enable_zoom(room)
				_check(screen.encloses(game.touch.get_node("Zoom").get_global_rect()), "zoom button")
			await _capture("follow", i)
			for step in 4:
				if is_instance_valid(game.touch):
					game.touch.get_node("Zoom").pressed.emit()
				else:
					room.change_zoom(1)
				_check(
					room.camera.position.is_equal_approx(room._overview) == (room.zoom_index == 3),
					"overview switch"
				)
			game._show_home()
	print("room view checks: %d failures" % failures)
	quit(int(failures != 0))


func _check_slider(room: Game.Kitchen, actor: int, level: int) -> void:
	var before := room.zoom_index
	var previous := 0.0
	var full := room.camera.fov if room.camera.projection == Camera3D.PROJECTION_PERSPECTIVE else room.camera.size
	for step in 31:
		room.set_zoom(step / 10.0)
		var fov := room.camera.fov if room.camera.projection == Camera3D.PROJECTION_PERSPECTIVE else room.camera.size
		_check(fov > previous, "FOV must increase in level %d at %.1f, actor %d" % [level + 1, step / 10.0, actor])
		previous = fov
	if actor == 0:
		_check(is_equal_approx(full, previous), "100% restores authored overview")
	room.set_zoom(before)


func _capture(mode: String, index: int) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var file := "res://../build/%s_%02d_%d.png" % [mode, index + 1, root.size.x]
	_check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(file)) == OK, file)


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1
