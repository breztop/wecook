extends SceneTree

const Layout := preload("res://ui/map_layout.gd")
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
	var cached = game._prepared_map
	check(cached != null and cached.get_node("Route").van != null, "map built while home is active")
	check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "preload preserves home camera")
	game._show_map()
	check(game.page == cached, "reuse prepared map")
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
	check(route.get_node("Landing").multimesh.instance_count == map.Catalog.NAMES.size(), "one landing per flag")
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
		var i := g * 2
		check(progress.available(i) and not progress.available(i + 1), "region entry")
		map.park(i + 1)
		map._enter()
		check(game.kitchen == null, "locked flag")
		progress.stars[i] = 1
		progress.stars[i + 1] = 1
		var low := Progress.new()
		low.stars[i + 1] = 1
		check(not low.can_open(g), "low star gate")
		progress.stars[i] = 3
		progress.stars[i + 1] = 3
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
	check(restored.gates == 15 and restored.total() == 24, "saved gates")
	progress.stars[8] = 1
	check(progress.available(9), "finale")
	var grouped := Progress.new()
	for group in Progress.GROUPS.size() - 1:
		var start: int = Progress.GROUPS[group]
		var end: int = Progress.GROUPS[group + 1]
		check(not grouped.available(end - 1), "group initially locked")
		grouped.stars[start - 1] = 1
		for index in range(start, end):
			check(grouped.available(index), "group flag %d" % (index + 1))
			if index < end - 1:
				grouped.stars[index] = 1
	var preview = map.get_node("Briefing/Preview")
	map.park(1)
	map.park(4)
	map._toggle()
	check(preview.texture == null and preview.kitchen == null, "overview releases preview")
	map._toggle()
	for i in 10:
		map.park(i)
		var deadline := Time.get_ticks_msec() + 5000
		while preview.kitchen == null and Time.get_ticks_msec() < deadline:
			await process_frame
		check(preview.texture is ViewportTexture, "live preview %d" % i)
		if preview.kitchen == null:
			quit(1)
			return
		check(preview.kitchen.scene_file_path == map.Catalog.folder(i) + "kitchen.tscn", "current kitchen")
		check(preview.viewport.find_world_3d() != root.find_world_3d(), "isolated preview world")
		check(preview.viewport.get_camera_3d() == preview.kitchen.camera and root.get_camera_3d() == route.camera, "separate cameras")
		check(not preview.kitchen.can_process() and game.kitchen == null, "no active gameplay")
		if i == 4:
			var cook = preview.kitchen.cooks[1]
			var start: Vector3 = cook.global_position
			preview.kitchen.motion.seek(3.25)
			check(cook.global_position.distance_to(start) > 0.5, "preview chef rides moving kitchen")
		if preview.kitchen.motion:
			await create_timer(0.15).timeout
			check(preview.kitchen.motion.clock > 0 and preview.kitchen.state.elapsed == 0, "scenery only")
		check(map.valid and route.vehicle.clear_at(Layout.stop(i), 15), "parking")
	map._toggle()
	check(preview.kitchen == null and preview.texture == null, "hide active preview")
	map._toggle()
	map.select_level(-1)
	route.target = Layout.stop(3) + Vector3.RIGHT * 3
	map._warm_preview()
	check(preview.index == 3 and not map.get_node("Briefing").visible, "warm before arrival")
	route.target = Vector3(200, 0, 200)
	map._warm_preview()
	check(preview.index == -1 and preview.texture == null, "release away from flag")
	for i in route.road_gates:
		check(not route.vehicle.clear_at(grid.spans[i].origin, 15), "closed road gate")
	grouped.stars.fill(1)
	route.refresh(grouped)
	for g in Layout.LINKS.size():
		for point in Layout.path(g):
			if not route.vehicle.clear_at(point, 15):
				check(false, "blocked road %d at %s" % [g, point])
				break
	map.park(9)
	map.get_node("Briefing/Next").pressed.emit()
	check(map.selected == 10 and route.labels[10].text == "11" and route.target == Layout.stop(10), "eleventh flag")
	for index in range(10, map.Catalog.NAMES.size()):
		map.park(index)
		check(route.vehicle.clear_at(Layout.stop(index), 15), "parking %d" % index)
		check(route.labels[index].text == "%02d" % (index + 1) and route.target == Layout.stop(index), "map flag %d" % (index + 1))
	check(route.labels[4].visible and route.labels[43].visible and map.get_node("Briefing/Next").disabled, "all flags on one map")
	map.park(9)
	map._enter()
	check(game.kitchen.co_op and game._level_index == 9, "duo campaign entry")
	game._show_map(true)
	check(game.page.progress != progress, "test isolation")
	DirAccess.remove_absolute(game.campaign_path)
	print("world checks: %d failures" % failures)
	quit(int(failures != 0))
