extends SceneTree
const Game := preload("res://game/game.gd")
const Screen := preload("res://ui/screen_layout.gd")
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, title: String) -> void:
	if not ok:
		failures += 1
		push_error(title)
func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await process_frame
	game._options(false)
	await process_frame
	var prefs = game.page
	var slider = prefs.find_child("UiMargin", true, false)
	check(slider is HSlider and slider.value == Screen.DEFAULT_MARGIN, "default margin control")
	if not slider is HSlider:
		quit(1)
		return
	slider.value = 36
	prefs._save()
	await process_frame
	check(Screen.user_margin == 36, "saved local margin")
	var cfg := ConfigFile.new()
	cfg.load(Game.Preferences.FILE)
	check(cfg.get_value("game", "ui_margin") == 36, "stored setting")
	game._district = &"restaurant"
	game._open_restaurant(2)
	await process_frame
	await process_frame
	var restaurant = game.page.get_child(0)
	var stage = restaurant.room.get_node("RestaurantStage")
	check(stage.find_children("*", "CollisionObject3D", true, false).is_empty(), "stage visual-only")
	check(stage.find_children("*", "MultiMeshInstance3D", true, false).size() > 8, "batched architecture")
	var ui = restaurant.ui
	for width in [1280, 1560, 960]:
		root.size = Vector2i(width, 720)
		await process_frame
		await process_frame
		var safe := Screen.safe_rect(ui.root)
		var left: Control = ui._hud_shop
		var right: Control = ui._hud_right
		check(left.position.x >= safe.position.x+11, "shop margin %d"%width)
		check(right.position.x+right.size.x <= safe.end.x-11, "right margin %d"%width)
		var pad = restaurant.controls.touch
		check(is_equal_approx(pad.center.x, safe.position.x+pad.CENTER.x), "shared joystick margin %d"%width)
		check(pad.buttons[&"use_station"].x <= safe.end.x-119, "shared buttons margin %d"%width)
	game._show_home()
	print("UI margin and restaurant stage: %d failures"%failures)
	quit(int(failures > 0))
