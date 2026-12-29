extends SceneTree

# Invoked by scripts/render_levels.py. Keep the scene catalog and gameplay
# setup in Godot so the command line tool never has to parse .tscn files.
const Game := preload("res://game/game.gd")
const Order := preload("res://levels/world_order.gd")
const Catalog := preload("res://levels/catalog.gd")
var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 5 or DisplayServer.get_name() == "headless":
		push_error("Use python3 scripts/render_levels.py with a graphical display.")
		quit(1)
		return
	var output := args[0]
	var mode := args[1]
	var number := args[2].to_int()
	var worker := args[3].to_int()
	var workers := args[4].to_int()
	if number < 0 or number > Catalog.NAMES.size():
		push_error("Level out of range (1–%d)" % Catalog.NAMES.size())
		quit(1)
		return
	game = preload("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	root.add_child(game)
	game.set_process_input(false)
	game.set_process(false)
	if mode in ["map", "world"]:
		# Unlock the flags in memory, without showing the debug selector.
		game.campaign.gates = 15
		game.campaign.stars.fill(3)
		for i in Catalog.NAMES.size():
			game.campaign.scores[i] = Catalog.rules(i).star_scores.z
		game._show_map()
		game.page.set_physics_process(false)
	var manifest := []
	for index in Catalog.NAMES.size():
		if (number and index != number - 1) or index % workers != worker:
			continue
		if mode == "world":
			_frame_world(index)
		elif mode == "map":
			if not _park(index):
				push_error("Preview unavailable for level %d" % (index + 1))
				quit(1)
				return
		else:
			game._unload_kitchen()
			game._select_level(index)
			game._start_shift(true)
			game.kitchen.set_physics_process(false)
			game.hud.visible = mode == "hud"
			if root.get_camera_3d() != game.kitchen.camera:
				push_error("Kitchen camera is not active")
				quit(1)
				return
		# Allow viewport textures, lighting and HUD layout to settle.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var filename := "overview.png" if mode == "world" else "level_%02d.png" % (index + 1)
		if frame == null or frame.save_png(output.path_join(filename)) != OK:
			push_error("Cannot save " + filename)
			quit(1)
			return
		var title := TranslationServer.translate(Catalog.NAMES[index])
		manifest.append([index + 1, title, filename])
		print("  %s  %s" % [filename, title])
	var file := FileAccess.open(output.path_join("levels.json"), FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify(manifest))
	file.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit()


func _frame_world(index: int) -> void:
	var map: Game.MapPage = game.page
	map.route.overview = true
	map.park(Order.stop_for_id(index))
	for child in map.get_children():
		if child is Control:
			child.hide()
	# Snap directly to the same full-map framing as the in-game overview.
	var route := map.route
	route.set_process(false)
	route.van.rotation.y = route.heading
	for label in route.labels:
		label.scale = Vector3.ONE * 1.85


func _park(index: int) -> bool:
	var map: Game.MapPage = game.page
	map.park(Order.stop_for_id(index))
	map.route.van.rotation.y = map.route.heading
	var preview := map.get_node("Briefing/Preview")
	preview.show_level(index)
	preview.render_now()
	return map.selected == Order.stop_for_id(index) and preview.texture != null and preview.kitchen.scene_file_path == Catalog.folder(index) + "kitchen.tscn"
