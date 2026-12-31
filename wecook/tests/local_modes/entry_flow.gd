extends SceneTree

const RoomCatalog := preload("res://modes/mode_catalog.gd")
const LocalCatalog := preload("res://modes/local_mode_catalog.gd")
const GameScene := preload("res://game/game.tscn")
const Home := preload("res://ui/home.gd")
const Challenge := preload("res://modes/challenge/challenge.gd")
const FreeKitchen := preload("res://modes/free_kitchen/free_kitchen.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)

func _frames(count := 2) -> void:
	for _i in count:
		await process_frame

func _run() -> void:
	check(RoomCatalog.ids() == [&"adventure", &"arena", &"restaurant", &"versus", &"versus_bao", &"versus_burger", &"versus_fry", &"versus_heat", &"versus_pasta", &"versus_pizza", &"versus_seafood", &"versus_shared"], "network room discovery includes registered arenas only")
	check(LocalCatalog.create(&"versus") == null, "network mode not accepted locally")
	check(LocalCatalog.create(&"unknown") == null, "unknown mode refused")
	var game = GameScene.instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await _frames()
	check(game.page is Home, "startup home")
	var face: Font = game.page.get_node("Briefing/Challenge").get_theme_font("font")
	for char in "承担浪源艺费资部仅件作删坊尝布持撤操支旋替档消添留称编自该谱辑销除":
		check(face.has_char(char.unicode_at(0)), "Shared home font covers former supplements: " + char)
	check(not game.lan.active, "home not connected")
	var local_actions := InputMap.get_actions()
	game.page.get_node("Briefing/Challenge").pressed.emit()
	await _frames()
	check(game.local_activity is Challenge and game.page == null, "challenge entered through home")
	check(not game.lan.active and game.kitchen == null, "challenge local-only")
	var challenge = game.local_activity
	check(challenge.start(&"last_sashimi"), "start actual kitchen")
	await _frames()
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(challenge._paused and challenge.kitchen.shift_paused, "focus lost pauses challenge")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(challenge._paused, "timed challenge explicit resume")
	challenge.configure(&"last_sashimi")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(4)
	check(game.page is Home and game.local_activity == null, "challenge Android back to home")
	check(not is_instance_valid(challenge), "challenge unloaded")
	game.page.get_node("Briefing/FreeKitchen").pressed.emit()
	await _frames()
	check(game.local_activity is FreeKitchen and game.page == null, "free kitchen entered from home")
	var free = game.local_activity
	check(free.edit_mode and free.world.shift_paused, "editor first")
	check(free.start({"preset": "fresh", "layout": free.layout, "editor": false}), "play edited layout")
	await _frames()
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(free.world.shift_paused, "free kitchen paused in background")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not free.world.shift_paused, "returns to active free kitchen")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(free.edit_mode, "play back returns to editor")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(4)
	check(game.page is Home and game.local_activity == null, "free editor back to home")
	check(not is_instance_valid(free), "free kitchen unloaded")
	check(InputMap.get_actions() == local_actions, "input map unchanged")
	check(not game.lan.active and RoomCatalog.ids() == [&"adventure", &"arena", &"restaurant", &"versus", &"versus_bao", &"versus_burger", &"versus_fry", &"versus_heat", &"versus_pasta", &"versus_pizza", &"versus_seafood", &"versus_shared"], "network mode discovery retained")
	check(game.page.get_node("Briefing/Multiplayer") != null and game.page.get_node("Briefing/Cookbook") != null, "old home entries preserved")
	game.queue_free()
	await _frames(4)
	print("LOCAL_MODE_ENTRY: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
