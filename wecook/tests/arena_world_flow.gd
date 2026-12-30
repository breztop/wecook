extends SceneTree

const Map := preload("res://ui/level_select.gd")
const MapScene := preload("res://ui/level_select.tscn")
const District := preload("res://ui/district.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)


func _run() -> void:
	var page := MapScene.instantiate() as Map
	page.district = &"arena"
	page.get_node("Route").district = &"arena"
	# A room mode switch prepares the district before attaching it to the
	# SceneTree. Flag cloth must keep its authored local scale and origin.
	var off_tree_route = page.get_node("Route")
	check(off_tree_route.prepare_next() and off_tree_route.flags.size()==District.Arena.NAMES.size(),"off-tree arena construction")
	for marker in off_tree_route.flags:
		var cloth = marker.get_node("Detail")
		check(cloth.position.is_zero_approx() and cloth.scale.is_equal_approx(Vector3.ONE*1.16),"flag cloth local transform retained before attaching")
	root.add_child(page)
	page.set_physics_process(false)
	check(page._count() == 7 and page.selected == 0, "seven actual arena venues")
	check(page.route.target == District.arena_stop(0), "van starts at first stop")
	check(page.arena_duration == 300 and page.duration_picker.item_count == 3, "5/10/15 minutes")
	for i in Map.ARENA_DURATIONS.size():
		page.duration_picker.item_selected.emit(i)
		check(page.arena_duration == Map.ARENA_DURATIONS[i], "host match duration option")
	page._update_parked_preview(Map.PARK_SECONDS)
	check(page.preview.index == 0 and page.preview._wanted == page.preview.ARENA_SCENES[0], "race preview at parked van")
	# Move with the actual vehicle steering API, not teleport buttons.
	page.select_level(-1)
	for i in 180:
		page.route.drive(Vector2.RIGHT,1.0/60.0,0)
		if page.route.target.x >= District.arena_stop(1).x - .18:
			break
	page.route.vehicle.velocity = Vector3.ZERO
	check(page._nearest_stop() == 1, "van can physically drive to second venue")
	page.select_level(1)
	page._update_parked_preview(Map.PARK_SECONDS)
	check(page.preview.index == 1 and page.preview._wanted == page.preview.ARENA_SCENES[1], "clash preview at parked van")
	check(ResourceLoader.exists(page.preview._wanted), "stage two scene available in integrated build")
	check(page.get_node("Briefing/CoOp").visible and not page.get_node("Briefing/Practice").visible and not page.get_node("Briefing/Split").visible, "one local action for the selected arena")
	var visited: Array[int] = []
	page.visit.connect(func(i): visited.append(i))
	page._enter()
	check(visited.size() == 1 and visited[0] == 1, "unified selection emits second level")
	# Reach third venue on the existing real south road, via its junction.
	page.select_level(-1)
	for i in 180:
		page.route.drive(Vector2.DOWN,1.0/60.0,0)
		if page.route.target.z >= District.arena_stop(2).z - .18:break
	page.route.vehicle.velocity=Vector3.ZERO
	for i in 180:
		page.route.drive(Vector2.LEFT,1.0/60.0,0)
		if page.route.target.x<=.18:break
	page.route.vehicle.velocity=Vector3.ZERO
	check(page._nearest_stop()==2,"van physically reaches third venue")
	page.select_level(2);page._update_parked_preview(Map.PARK_SECONDS)
	check(page.preview.index==2 and page.preview._wanted==District.Arena.SCENES[2],"third preview matches actual registry")
	page._enter()
	check(visited==[1,2],"third arena emits its real index")

	page._toggle()
	check(page.route.overview and not page.get_node("Briefing").visible and page.preview.index == -1,"whole island map and preview cleanup")
	page._toggle()
	check(page.arena_duration == 900 and page.selected == 2, "duration and selection retained")
	page.queue_free()
	await process_frame

	var guest := MapScene.instantiate() as Map
	guest.district = &"arena"
	guest.get_node("Route").district = &"arena"
	guest.guest = true
	guest.players = 2
	root.add_child(guest)
	check(guest.duration_picker.disabled and not guest.duration_picker.visible, "guest cannot choose duration")
	check(guest.get_node("Briefing/CoOp").disabled, "only host can enter match")
	guest.queue_free()
	await process_frame
	print("Arena world checks: %d failures" % failures)
	quit(int(failures > 0))
