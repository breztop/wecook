extends SceneTree
const Game := preload("res://game/game.gd")
const Catalog := preload("res://levels/catalog.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
func _initialize(): call_deferred("_run")
func _run():
	var arguments := OS.get_cmdline_user_args()
	assert(arguments.size() == 1)
	var roots: Array = JSON.parse_string(FileAccess.get_file_as_string(arguments[0]))
	for path in roots:
		assert(ResourceLoader.exists("res://" + path), path)
	for i in Catalog.NAMES.size():
		assert(Catalog.rules(i) != null)
		assert(load(Catalog.folder(i) + "kitchen.tscn") is PackedScene)
	var item_script: Script = ItemView
	var constants := item_script.get_script_constant_map()
	var foods: Dictionary = constants.get("FOOD", constants.get("FOOD_PATHS", {}))
	assert(not foods.is_empty())
	for value in foods.values():
		assert(value is PackedScene or (value is String and ResourceLoader.exists(value)))
		if value is String:
			assert(load(value) is PackedScene, value)
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	root.add_child(game)
	await process_frame
	assert(game.page is Game.Home)
	game._show_map(true)
	await process_frame
	assert(game.page is Game.MapPage)
	for level in [1,13,14,15,16,21,22,23,37,38,39,40,41,42,43,44]:
		game._unload_kitchen()
		game._select_level(level-1)
		game._start_shift(true)
		game.kitchen.set_physics_process(false)
		await process_frame
		assert(game.kitchen.co_op and game.kitchen.cooks[2].visible)
		assert(game.kitchen.stations.size()>10)
		print("RELEASE_ENTRY_PASS ", level)
	print("RELEASE_PACK_PASS roots=",roots.size()," levels=",Catalog.NAMES.size()," foods=",foods.size())
	game.queue_free()
	await process_frame
	await process_frame
	quit()
