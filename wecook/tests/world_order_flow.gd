extends SceneTree

const Game := preload("res://game/game.gd")
const Order := preload("res://levels/world_order.gd")
const Catalog := preload("res://levels/catalog.gd")
const Progress := preload("res://game/campaign_progress.gd")
const Layout := preload("res://ui/map_layout.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	check(Order.IDS.size() == Layout.CENTERS.size()*2 + Layout.LANDINGS.size() + Order.TUTORIAL_IDS.size(), "one map stop per authored location")
	check(Order.IDS.size() == Order.DISPLAY_GROUPS[-1], "last region boundary")
	var seen := {}
	for i in Order.IDS.size():
		var id := Order.level_id(i)
		check(id in range(Catalog.NAMES.size()) and not seen.has(id), "unique valid id at stop %d" % i)
		seen[id] = true
		check(Order.stop_for_id(id) == i and Order.display_number(id) == i+1, "bidirectional mapping")
		check(ResourceLoader.exists(Catalog.folder(id)+"kitchen.tscn"), "stable scene exists")
	check(Order.stop_for_id(19) == 21 and Order.stop_for_id(18) == 22, "raft before traffic; stable original level IDs")
	check(Order.physical_stop(21) == 18 and Order.physical_stop(22) == 19, "same route and stop positions")
	var swapped := Progress.new()
	swapped.stars[19] = 2
	swapped.scores[19] = 819
	swapped.stars[18] = 3
	swapped.scores[18] = 918
	check(swapped.stars_at(21) == 2 and swapped.scores_at(21) == 819, "raft records stay with level 20")
	check(swapped.stars_at(22) == 3 and swapped.scores_at(22) == 918, "traffic records stay with level 19")
	var first := Order.level_id(0)
	var second := Order.level_id(1)
	var p := Progress.new()
	check(p.last == first and p.available(first) and not p.available(second), "initial unlock by stop, not id")
	p.stars[first] = 3
	p.scores[first] = 1234
	p.stars[second] = 2
	p.scores[second] = 567
	p.last = second
	var saved := p.data()
	var clone := Progress.new()
	check(clone.apply(saved) and clone.data()==saved, "stable save and network data")
	check(clone.stars_at(0)==3 and clone.scores_at(1)==567 and not clone.can_open(0), "stars follow levels and gate checks tutorial")
	clone.stars[44]=3
	check(clone.can_open(0) and clone.total()==8, "tutorial gates and stars count normally")
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	root.add_child(game)
	await process_frame
	game._show_map(true)
	await process_frame
	var map: Game.MapPage = game.page
	map.set_physics_process(false)
	map.progress = clone
	map.route.refresh(clone)
	map.park(1)
	check(map.selected==1 and map._saved_stop()==1, "saved stable level returns to ordered stop")
	check(map.get_node("Briefing/Name").text.begins_with("02") and map.get_node("Briefing/Name").text.contains(tr(Catalog.NAMES[second])), "display number + stable scene name")
	check(map.record.text.contains("567"), "record at selected stop")
	check(map.route.labels[0].get_child(2).visible and not map.route.labels[1].get_child(2).modulate == Color.WHITE, "map stars attached to ordered stops")
	map.preview.show_level(map._preview_id())
	check(map.preview.index==second and map.preview._wanted==Catalog.folder(second)+"kitchen.tscn", "preview uses stable scene id")
	var emitted: Array[int] = []
	map.level_requested.connect(func(id): emitted.append(id))
	map.start_requested.disconnect(game._enter_kitchen)
	map.progress.all_levels=true
	map.park(1)
	map._enter()
	check(emitted==[second] and game._level_index==second, "map enters stable id")
	game._select_level(second)
	check(map.selected==1, "direct id select parks at mapped stop")
	game._start_shift(true)
	await process_frame
	check(game.kitchen.scene_file_path==Catalog.folder(second)+"kitchen.tscn", "actual correct kitchen")
	check(game.kitchen.co_op and game.kitchen.cooks[2].visible, "two-player entry")
	check(game.hud.top.get_node("LevelBadge/Level").text=="02", "HUD uses displayed number")
	game._return_to_map()
	await process_frame
	map = game.page
	map.progress.all_levels = true
	var last := Order.IDS.size()-1
	check(last == 47 and Order.level_id(last) == 47 and Order.physical_stop(last) == 44, "new display48 has unique stable and physical identity")
	var new_link := -1
	for i in Layout.LINKS.size():
		if Layout.LINKS[i][0] == 44 and Layout.LINKS[i][1] == 45: new_link = i
	check(new_link >= 0, "new flag linked to previous landing")
	if new_link >= 0:
		for point in Layout.path(new_link):
			check(map.route.vehicle.clear_at(point,15), "new road driveable %s support=%s props=%s"%[point,map.route.vehicle.terrain.supports_car(point),map.route.vehicle.clear_of_props(point)])
	map.park(last)
	check(map.get_node("Briefing/Name").text.begins_with("48"),"actual new flag name")
	if "--capture" in OS.get_cmdline_user_args():
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://world48_flag.png")
	map._enter()
	game._start_shift(true)
	await process_frame
	check(game.kitchen.scene_file_path == Catalog.folder(47)+"kitchen.tscn" and game.kitchen.co_op, "real new two-player scene entry")
	check(game.hud.top.get_node("LevelBadge/Level").text == "48", "new displayed HUD")
	if "--capture" in OS.get_cmdline_user_args():
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://world48_kitchen.png")
	game._return_to_map()
	await process_frame
	check(game.page is Game.MapPage and game.page.selected == last, "return to new flag")
	game.queue_free()
	await process_frame
	print("WORLD ORDER: ", checks," checks, ", failures," failures, first ids ",first,"/",second)
	quit(int(failures>0))
