extends SceneTree

const Layout := preload("res://ui/map_layout.gd")
const Game := preload("res://game/game.gd")
const Order := preload("res://levels/world_order.gd")
const Progress := preload("res://game/campaign_progress.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failures += 1


func _run() -> void:
	var game = load("res://game/game.tscn").instantiate()
	var prefix := "user://world_test_%d" % Time.get_ticks_usec()
	game.record_path = prefix + "1.cfg"
	game.level_02_record_path = prefix + "2.cfg"
	game.record_prefix = prefix
	game.campaign_path = prefix + "world.cfg"
	root.add_child(game)
	var progress = game.campaign
	for frame in 14:
		await process_frame
	check(game._prepared_map == null, "idle home does not build a world")
	check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "home camera")
	# Current home Play opens the room lobby; enter the actual offline
	# campaign route instead of the obsolete direct-home callback.
	game._show_map()
	for frame in 20:await process_frame
	check(game.page is Game.MapPage,"open the requested offline world")
	var map = game.page
	var route = map.route
	var grid = route.vehicle.terrain
	for id in [
		"Landing",
		"Kerb",
		"Scree",
		"Meadow",
		"Junction",
		"Planter",
		"SwitchRim",
		"Clockhouse",
		"Bakery",
		"NoodleBar",
		"Beacon",
		"Orchard",
		"PetalTree",
		"Bunting"
	]:
		var batch: MultiMeshInstance3D = route.get_node(id)
		check(batch.multimesh.mesh.get_aabb().has_volume(), "detail mesh %s" % id)
		check(batch.multimesh.instance_count > 0, "populated %s" % id)
	check(route.get_node("Landing").multimesh.instance_count == Order.IDS.size(), "one landing per normal and tutorial flag")
	var landings=route.get_node("Landing").multimesh
	for index in Order.IDS.size():
		var tutorial:=Order.tutorial(Order.level_id(index))
		var scale:Vector3=route.flag_landing_size(tutorial)
		check(is_equal_approx(scale.x,.62 if tutorial else 1.0),"tutorial only landing visual smaller")
		if DisplayServer.get_name()!="headless":
			check(landings.get_instance_transform(index).basis.get_scale().is_equal_approx(scale),"actual renderer landing transform")
	landings=null
	check(route.van.has_node("CateringRack"), "van detail follows the vehicle")
	check(
		route.get_node("Clockhouse").material_override == route.details.paint,
		"vertex colour shader"
	)
	check(route.get_node("Junction").multimesh.instance_count == Layout.CENTERS.size(), "one junction per region")
	check(route.get_node("SwitchRim").multimesh.instance_count == 4, "one rim per switch")
	check(
		route.sun.directional_shadow_max_distance > route.camera.position.distance_to(route.target),
		"parking in shadow range"
	)
	for bridge in route.bridges:
		check(bridge.get_node("Piling").multimesh.instance_count == 6, "piles follow deck")
		var count := 0
		for id in ["Plank0", "Plank1"]:
			count += bridge.get_node(id).multimesh.instance_count
		check(count == 19, "planks follow moving deck")
	var tiers := {}
	for key in grid.heights:
		check(grid.cell(grid.center(key)) == key, "hex round trip")
		tiers[grid.heights[key]] = true
	check(tiers.has(-1) and tiers.has(0) and tiers.has(6), "shore, roads and high ridges")
	for i in 6:
		var shared: Vector3 = (grid.corners[i] + grid.corners[(i + 1) % 6]) * 0.5
		check(grid.cell(shared * 0.99) == Vector2i.ZERO, "hex interior")
		check(grid.cell(shared * 1.01) == grid.NEIGHBORS[i], "hex shared edge")
	for region in 5:
		var c: Vector3 = Layout.CENTERS[region]
		for entry in Layout.DISTRICTS[region]:
			var base := c + Vector3(entry[1], 0, entry[2])
			check(grid.supports_car(base), "level foundation for %s" % entry[0])
		for side in 2:
			for j in 21:
				var sample := c.lerp(Layout.stop(region * 2 + side), j / 20.0)
				check(route.vehicle.clear_at(sample, 0), "road to flag %s" % sample)
		if region < 4:
			check(route.vehicle.clear_at(Layout.pad(region), 0), "reachable switch")
	for g in 4:
		var side := Layout.direction(g).cross(Vector3.UP)
		for j in range(-20, 21):
			check(
				not route.vehicle.clear_at(Layout.middle(g) + side * j * 0.4, 0),
				"closed crossing bypass"
			)
	check(map.selected == 0 and progress.total() == 0, "new campaign")
	check(not route.vehicle.clear_at(Vector3(0, 0, 70), 15), "water collision")
	for obstacle in route.vehicle.obstacles:
		check(not route.vehicle.clear_at(obstacle, 15), "building collision")
	for g in 4:
		var i := Order.stop_from_physical(g*2)
		var j := Order.stop_from_physical(g*2+1)
		var a := Order.level_id(i)
		var b := Order.level_id(j)
		check(progress.available_stop(i) and not progress.available_stop(j), "region entry")
		map.park(j)
		map._enter()
		check(game.kitchen == null, "locked flag")
		progress.stars[a] = 1
		progress.stars[b] = 1
		var low := Progress.new()
		low.stars[b] = 1
		check(not low.can_open(g), "low star gate")
		progress.stars[a] = 3
		progress.stars[b] = 3
		var tutorial := Order.stop_from_physical(-g-1)
		if tutorial >= 0: progress.stars[Order.level_id(tutorial)] = 3
		check(not route.vehicle.clear_at(Layout.middle(g), progress.gates), "closed crossing")
		route.target = Layout.pad(g)
		await physics_frame
		await physics_frame
		check(progress.gates & (1 << g) != 0, "switch triggered")
		check(route.labels[i].get_child(2).visible, "star badge")
		await create_timer(1.4).timeout
		for step in 101:
			var p: Vector3 = Layout.CENTERS[g].lerp(Layout.CENTERS[g + 1], step / 100.0)
			check(route.vehicle.clear_at(p, progress.gates), "passable bridge %d at %s" % [g, p])
	progress.path = game.campaign_path
	progress.save()
	var restored := Progress.new()
	restored.restore(game.campaign_path)
	check(restored.gates == 15 and restored.total() == 33, "saved gates")
	progress.stars[Order.level_id(Order.stop_from_physical(8))] = 1
	check(progress.available(9), "finale")
	var grouped := Progress.new()
	for group in Progress.GROUPS.size() - 1:
		var start: int = Progress.GROUPS[group]
		var end: int = Progress.GROUPS[group + 1]
		check(not grouped.available(Order.level_id(Order.stop_from_physical(end - 1))), "group initially locked")
		grouped.stars[Order.level_id(Order.stop_from_physical(start - 1))] = 1
		for index in range(start, end):
			var stop := Order.stop_from_physical(index)
			var id := Order.level_id(stop)
			check(grouped.available(id), "group flag %d" % (stop + 1))
			if index < end - 1:
				grouped.stars[id] = 1
	var preview = map.get_node("Briefing/Preview")
	map.park(1)
	map.park(4)
	map._toggle()
	check(preview.texture == null and preview.kitchen == null, "overview releases preview")
	map._toggle()
	for i in Order.DISPLAY_GROUPS[0]:
		var id := Order.level_id(i)
		map.park(i)
		if i == 0:
			check(preview.loading_label.is_visible_in_tree(), "loading hint during parking delay")
			await create_timer(0.28).timeout
			check(preview.loading_label.visible_characters == preview.loading_label.get_total_character_count() - 2, "preview dots animate")
		var deadline := Time.get_ticks_msec() + 5000
		while preview.kitchen == null and Time.get_ticks_msec() < deadline:
			await process_frame
		check(not preview.loading_label.visible and preview.dots.is_stopped(), "ready preview stops loading hint")
		check(preview.texture is ViewportTexture, "live preview %d" % i)
		if preview.kitchen == null:
			quit(1)
			return
		check(preview.kitchen.scene_file_path == map.Catalog.folder(id) + "kitchen.tscn", "current kitchen")
		check(preview.cached_scene(id) != null and preview.cached_scene(id) == ResourceLoader.get_cached_ref(preview.kitchen.scene_file_path), "parked scene stays warm")
		check(preview.cached_scene(Order.level_id(i + 1)) == null, "do not reuse another level")
		check(preview.viewport.find_world_3d() != root.find_world_3d(), "isolated preview world")
		check(preview.viewport.get_camera_3d() == preview.kitchen.camera and root.get_camera_3d() == route.camera, "separate cameras")
		check(not preview.kitchen.can_process() and game.kitchen == null, "no active gameplay")
		if id == 4:
			var cook = preview.kitchen.cooks[1]
			var start: Vector3 = cook.global_position
			preview.kitchen.motion.seek(3.25)
			check(cook.global_position.distance_to(start) > 0.5, "preview chef rides moving kitchen")
		if preview.kitchen.motion:
			await create_timer(0.15).timeout
			check(preview.kitchen.motion.clock > 0 and preview.kitchen.state.elapsed == 0, "scenery only")
		check(map.valid and route.vehicle.clear_at(Layout.campaign_stop(i), 15), "parking")
	map._toggle()
	check(preview.kitchen == null and preview.texture == null, "hide active preview")
	map._toggle()
	map.select_level(-1)
	route.target = Layout.stop(3) + Vector3.RIGHT * 3
	map._update_parked_preview(1.0)
	check(preview.index == -1 and not map.get_node("Briefing").visible, "no load near a flag")
	map.park(3)
	route.vehicle.velocity = Vector3.RIGHT
	map._update_parked_preview(1.0)
	check(preview.index == -1, "driving through a stop does not load a kitchen")
	route.vehicle.velocity = Vector3.ZERO
	map._update_parked_preview(0.1)
	check(preview.index == -1, "ignore brief stops")
	map._update_parked_preview(map.PARK_SECONDS)
	check(preview.index == Order.level_id(3), "request only the parked kitchen")
	route.vehicle.velocity = Vector3.RIGHT
	map._update_parked_preview(0.01)
	check(preview.index == -1 and preview.cached_scene(Order.level_id(3)) == null and preview.texture == null, "release on departure")
	# Cancel between attaching the scene and drawing its first preview frame.
	map.park(13)
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var limit := Time.get_ticks_msec() + 5000
	while preview._pending == null and Time.get_ticks_msec() < limit:
		await process_frame
	check(preview._pending != null, "preview created before first draw")
	check(preview.loading_label.is_visible_in_tree(), "loading hint until first draw")
	map._toggle()
	check(preview.dots.is_stopped(), "overview stops loading hint")
	await process_frame
	await process_frame
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= before, "cancelled preview owns all helpers")
	map._toggle()
	for i in route.road_gates:
		check(not route.vehicle.clear_at(grid.spans[i].origin, 15), "closed road gate")
	grouped.stars.fill(1)
	route.refresh(grouped)
	for g in Layout.LINKS.size():
		for point in Layout.path(g):
			if not route.vehicle.clear_at(point, 15):
				check(false, "blocked road %d at %s" % [g, point])
				break
	map.park(Order.DISPLAY_GROUPS[0]-1)
	map.get_node("Briefing/Next").pressed.emit()
	check(map.selected == 13 and route.labels[13].text == "14" and route.target == Layout.campaign_stop(13), "fourteenth flag")
	for index in range(Order.DISPLAY_GROUPS[0], Order.IDS.size()):
		map.park(index)
		check(route.vehicle.clear_at(Layout.campaign_stop(index), 15), "parking %d" % index)
		check(route.labels[index].text == "%02d" % (index + 1) and route.target == Layout.campaign_stop(index), "map flag %d" % (index + 1))
	check(route.labels[4].visible and route.labels[Order.IDS.size()-1].visible and map.get_node("Briefing/Next").disabled, "all flags on one map")
	map.park(Order.stop_for_id(9))
	var terrain_ref = weakref(grid)
	var batch_ref = weakref(route.get_node("Landing").multimesh)
	grid = null
	map._enter()
	check(game.kitchen.co_op and game._level_index == 9, "duo campaign entry")
	await process_frame
	await process_frame
	check(game._prepared_map == null and not is_instance_valid(map) and not is_instance_valid(preview), "match releases map and preview")
	check(terrain_ref.get_ref() == null and batch_ref.get_ref() == null, "match releases terrain and map batches")
	check(not ResourceLoader.has_cached("res://assets/map/LS_VAN.glb"), "match releases map van")
	var old_kitchen = game.kitchen
	game._show_map(true)
	await process_frame
	check(not is_instance_valid(old_kitchen) and game.page.route.van != null, "return rebuilds world without old kitchen")
	check(game.page.progress != progress, "test isolation")
	game._show_home()
	await process_frame
	await process_frame
	check(game._prepared_map == null and not is_instance_valid(map), "return home without rebuilding map")
	DirAccess.remove_absolute(game.campaign_path)
	print("world checks: %d failures" % failures)
	quit(int(failures != 0))
