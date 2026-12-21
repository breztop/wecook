extends Node

const GAME := "res://game/game.tscn"
var loading := false
var home_drawn := false
var intro_ready := false
@onready var splash := $Splash


func _ready() -> void:
	preload("res://game/save_policy.gd").start()
	splash.get_node("Screen/Tagline").add_theme_font_override("font", preload("res://assets/ui/fonts/Chinese.otf"))
	splash.presentation_complete.connect(_intro_ready)
	var scene: PackedScene
	# Headless runs have no splash frames to present while loading.
	if DisplayServer.get_name() != "headless" and ResourceLoader.load_threaded_request(GAME, "PackedScene") == OK:
		loading = true
		while ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		scene = ResourceLoader.load_threaded_get(GAME)
		loading = false
	if not scene:
		scene = load(GAME)
	if not scene:
		push_error("Could not load the home scene")
		splash.get_node("Screen/Tagline").text = "Unable to load WeCook"
		return

	# Keep the opaque splash above the real home scene until it has rendered.
	var tree := get_tree()
	await tree.process_frame
	var game := scene.instantiate()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(game)
	if DisplayServer.get_name() == "headless":
		await tree.process_frame
	else:
		await RenderingServer.frame_post_draw
	home_drawn = true
	if not intro_ready:
		await splash.presentation_complete
	splash.release()
	await splash.finished
	tree.current_scene = game
	game.process_mode = Node.PROCESS_MODE_INHERIT
	queue_free()


func _intro_ready() -> void:
	intro_ready = true


func _exit_tree() -> void:
	if loading:
		ResourceLoader.load_threaded_get(GAME)
