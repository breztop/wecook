extends "res://tests/red_wall_flow.gd"
func _run()->void:
	root.size=Vector2i(1280,720)
	kitchen=load("res://levels/level_43/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	kitchen.set_view(0);kitchen.set_zoom(3)
	kitchen.cooks[1].position=Vector3(0,.025,-1.18)
	kitchen.cooks[2].position=Vector3(0,.025,1.18)
	kitchen.cooks[1].face(Vector3.BACK);kitchen.cooks[2].face(Vector3.FORWARD)
	kitchen.refresh_world()
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if args.size():
		check(root.get_texture().get_image().save_png(args[0]+"/overview.png")==OK,"actual overview")
	print("WORLD46_VIEW ",checks," checks ",failures," failures")
	kitchen.free();quit(int(failures>0))
