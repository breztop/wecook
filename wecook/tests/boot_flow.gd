extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	assert(current_scene.has_node("Splash"))
	var saw_home := false
	var frames := 0
	for frame in 5000:
		await process_frame
		if current_scene and current_scene.name == "Boot":
			if "--skip" in OS.get_cmdline_user_args() and frame == 60:
				current_scene.get_node("Splash").skip()
			if current_scene.home_drawn:
				saw_home = true
				assert(root.get_node("Game").process_mode == Node.PROCESS_MODE_DISABLED)
		if saw_home and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.resize(32, 18, Image.INTERPOLATE_BILINEAR)
			var peak := 0.0
			for y in 18:
				for x in 32:
					peak = maxf(peak, image.get_pixel(x, y).get_luminance())
			if current_scene.name == "Game" or current_scene.intro_ready:
				frames += 1
				if peak < 0.2:
					push_error("Blank transition frame %d" % frame)
					quit(1)
					return
		if current_scene and current_scene.name == "Game":
			assert(saw_home and current_scene.can_process())
			assert(current_scene.page.title.text == "wecook")
			print("Boot OK ", frame, " transition frames checked ", frames)
			quit()
			return
	push_error("Splash did not finish")
	quit(1)
