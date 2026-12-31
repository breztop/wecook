extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const View = preload("res://modes/restaurant/world/dining_camera.gd")
var failures := 0
var checks := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _run() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.begin(1, {"mode":"practice"})
	await process_frame
	var room = game.room
	check(game.ui.root.find_child("RestaurantView",true,false)==null,"no independent view slider")
	game.command("menu")
	await process_frame
	var slider = game.ui.pause_page.get_node("Dialog/View")
	check(slider is HSlider and room.view_camera.actor >= 0 and game.ui.pause_page.scene_file_path == "res://ui/pause_menu.tscn", "actual identical pause view control")
	slider.value = 1.0
	room.draw(game.rules.s, 0.0)
	check(room.view_camera.actor == 0 and room.view_camera.zoom == 1.0, "slider controls local view")
	var near_size = room.camera.size
	slider.value = 3.0
	room.draw(game.rules.s, 0.0)
	check(room.camera.size > near_size and room.view_camera.zoom == 3.0, "full overview")
	game.command("pause")
	game.begin(4, {"mode":"practice"})
	await process_frame
	check(room.view_camera.actor == -1, "one-device four chefs share overview")
	game.command("menu")
	check(not game.ui.pause_page.get_node("Dialog/View").visible, "no personal slider in shared screen")
	game.command("pause")
	var state = game.rules.s.duplicate(true)
	# Verify same local-view renderer for every possible assigned network seat,
	# across portrait-safe/narrow landscape and wide aspect ratios.
	for width in [960,1280,1560]:
		root.size = Vector2i(width,720)
		await process_frame
		var viewport := root.get_visible_rect()
		for actor in 4:
			for step in [0,5,10,15,20,25,30]:
				for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
					room.chefs[actor].position = Vector3(corner.x*7.2,0,corner.y*4.8)
					room.chefs[actor].velocity = Vector3.ZERO
					room.view_camera.set_view(actor,step/10.0)
					room.view_camera.frame(room.camera,viewport.size,room.chefs,false,0.0)
					var focus: Vector3 = room.chefs[actor].position + Vector3.UP*.45
					check(viewport.grow(-10).has_point(room.camera.unproject_position(focus)), "seat %d width %d zoom %d corner %s" % [actor,width,step,corner])
	check(game.rules.s == state, "visual changes do not modify room state")
	room.view_camera.set_view(3,0.0)
	room.view_camera.frame(room.camera, root.get_visible_rect().size,room.chefs,false,0.0)
	room.view_camera.set_view(3,3.0)
	for i in 120:
		room.view_camera.frame(room.camera,root.get_visible_rect().size,room.chefs,false,1.0/60.0)
	var expected: Vector3 = View.overview_frame(root.get_visible_rect().size,0,false).origin
	check(room.camera.position.distance_to(expected)<.01,"smooth return to stable overview")
	print("Restaurant view: %d checks, %d failures"%[checks,failures])
	quit(int(failures > 0))
