extends SceneTree

const Catalog := preload("res://levels/catalog.gd")


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var output := ProjectSettings.globalize_path("res://../build/previews")
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	for i in Catalog.NAMES.size():
		if "--sushi" in OS.get_cmdline_user_args() and i >= 3:
			break
		if "--later" in OS.get_cmdline_user_args() and i < 3:
			continue
		var kitchen = load(Catalog.folder(i) + "kitchen.tscn").instantiate()
		root.add_child(kitchen)
		kitchen.set_physics_process(false)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(384, 216, Image.INTERPOLATE_LANCZOS)
		if shot.save_webp(output.path_join("%02d.webp" % (i + 1))) != OK:
			quit(1)
			return
		kitchen.free()
	quit()
