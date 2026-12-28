extends SceneTree

const Game := preload("res://game/game.gd")
const Kitchen := Game.Kitchen
var failures := 0
var checks := 0
var pans_at_full := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func _chef_on_screen(room: Kitchen) -> bool:
	var focus := room.cooks[1].global_position + Vector3.UP * 0.45
	var screen := root.get_visible_rect()
	var margin := screen.size * Vector2(0.03, 0.03)
	return not room.camera.is_position_behind(focus) and Rect2(screen.position + margin, screen.size - margin * 2).has_point(room.camera.unproject_position(focus))

func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# Test the actual campaign solo-practice entry. Use stress positions near
	# playable bounds rather than depending on incidental furniture placement.
	for level in Game.Catalog.NAMES.size():
		game._select_level(level)
		game._start_practice()
		var room := game.kitchen
		room.set_physics_process(false)
		await process_frame
		_check(room.state.practice and room.follow_actor == 1 and room.is_processing(), "solo entry %d" % (level + 1))
		for width in [1280, 960, 1600]:
			root.size = Vector2i(width, 720)
			await process_frame
			for step in [0, 5, 10, 20, 27, 29, 30]:
				room.set_zoom(step / 10.0)
				for axis in [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
					var location: Vector2 = axis * room.bounds * .94
					var cook := room.cooks[1]
					cook.position = Vector3(location.x, 0.025, location.y)
					cook.velocity = Vector3.ZERO
					room._process(1.0 / 60.0)
					_check(_chef_on_screen(room), "level %d viewport %d zoom %.1f corner %s" % [level+1, width, room.zoom_index, axis])
					if step == 30 and not room.camera.position.is_equal_approx(room._overview):
						pans_at_full += 1
				# Same view should be stable, instead of accumulating translation.
				for frame in 60:
					room._process(1.0 / 60.0)
				var settled := room.camera.position
				for frame in 60:
					room._process(1.0 / 60.0)
				_check(settled.distance_to(room.camera.position) < 0.001, "stable camera level %d" % (level + 1))
		game._show_home()
		await process_frame
	_check(pans_at_full > 0, "full view catches off-screen corners")
	# The real menu adjusts view even while paused, resumes tracking and keeps
	# the setting on a restart. Return to the shared local camera for two cooks.
	game._select_level(0)
	game._start_solo()
	var room := game.kitchen
	game._pause()
	var slider: HSlider = game.page.get_node("Dialog/View")
	slider.value = 0.8
	_check(is_equal_approx(room.zoom_index, .8) and room.shift_paused, "pause slider")
	game._resume()
	_check(not room.shift_paused and room.is_processing(), "resume")
	game._restart()
	_check(room.follow_actor == 1 and is_equal_approx(room.zoom_index, .8), "restart framing")
	game._start_shift(true)
	_check(room.follow_actor == 0 and not room.is_processing() and room.camera.position.is_equal_approx(room._overview), "shared duo camera")
	# Network presentation still uses its existing tracking policy, even for
	# a one-cook networked kitchen, and full view remains fixed.
	room.networked = true
	room.set_view(1)
	room.set_zoom(0.8)
	_check(not room._solo_camera_follow and room.is_processing(), "network tracking unchanged")
	room.set_zoom(3)
	_check(not room.is_processing() and room.camera.position.is_equal_approx(room._overview), "network overview unchanged")
	game._show_home()
	print("Solo camera: %d checks, %d full-view safety pans, %d failures" % [checks, pans_at_full, failures])
	quit(int(failures != 0))
