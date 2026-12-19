extends Node

const GAME := "res://game/game.tscn"
var loader := Thread.new()
var home_drawn := false
var intro_ready := false
@onready var splash := $Splash


func _ready() -> void:
	splash.get_node("Screen/Tagline").add_theme_font_override("font", preload("res://ui/fonts/Chinese.otf"))
	splash.presentation_complete.connect(_intro_ready)
	var scene: PackedScene
	if loader.start(_load_game) == OK:
		while loader.is_alive():
			await get_tree().process_frame
		scene = loader.wait_to_finish()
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


static func _load_game() -> PackedScene:
	return ResourceLoader.load(GAME)


func _exit_tree() -> void:
	if loader.is_started():
		loader.wait_to_finish()
