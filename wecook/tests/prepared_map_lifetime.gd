extends SceneTree
## The speculative home map must only survive while a map consumer is possible.
const MAP_KIT := "res://assets/original/WC_MAP_DETAILS.glb"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		push_error(reason)


func settle(frames := 22) -> void:
	for frame in frames:
		await process_frame


func inactive_map(game, label: String) -> void:
	check(game._prepared_map == null, label + ": no speculative campaign map")
	check(not ResourceLoader.has_cached(MAP_KIT), label + ": imported kit is not held by a global script")


func _run() -> void:
	var game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await settle()
	inactive_map(game, "idle home")
	game.page.play_requested.emit()
	var prepared = game._prepared_map
	check(is_instance_valid(prepared), "map request starts preparation")
	await settle()
	check(game.page == prepared, "normal map navigation still consumes the prebuilt map")
	game._show_home()
	await settle()
	game._open_local_activity(&"free_kitchen")
	await settle()
	inactive_map(game, "free kitchen")
	check(is_instance_valid(game.local_activity), "free kitchen entry still works")
	game._show_home()
	await settle()
	game._open_cookbook()
	await settle()
	inactive_map(game, "cookbook")
	check(is_instance_valid(game.page), "cookbook entry still works")
	game._show_home()
	await settle()
	game._select_level(13)
	game._start_solo()
	await settle()
	inactive_map(game, "direct solo entry")
	check(is_instance_valid(game.kitchen), "solo kitchen still enters")
	game._show_home()
	await settle()
	inactive_map(game, "returned home")
	game.free()
	await settle(4)
	print("prepared map lifetime: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
	quit(1 if failures else 0)
