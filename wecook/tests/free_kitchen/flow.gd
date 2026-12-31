extends SceneTree
## Isolated world QA; use real scene, stations and interact/advance paths.
const Mode := preload("res://modes/free_kitchen/free_kitchen.tscn")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Item := State.Item
const Presets := preload("res://modes/free_kitchen/free_presets.gd")
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
var mode: Node
var kitchen: Kitchen
var checks := 0
var failed := 0
var draft_directory := "user://free_kitchen_draft_qa_%d" % Time.get_ticks_usec()
var sync_events := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error("FAIL: " + message)


func _stock(item: State.Item) -> StringName:
	return StringName("stock_%d" % item)


func use(id: StringName, hold := 0.0, actor := 1) -> void:
	var station: Kitchen.Station = kitchen.stations.get(id)
	if station == null:
		check(false, "Missing station " + id)
		return
	var cook := kitchen.cooks[actor]
	for dir in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var at: Vector3 = station.position + dir * (station.reach_size.x * .5 + .43 if absf(dir.x) > 0 else station.reach_size.y * .5 + .43)
		if not kitchen.flight._clear(at):
			continue
		cook.position = at
		cook.face(-dir)
		if kitchen.target_for(cook) == id and kitchen.state.can_use(actor, id) and kitchen.try_interact(actor, id):
			if hold > 0:
				kitchen.advance_work(hold + .001, {actor: id})
			kitchen.refresh_world()
			check(true, "Use " + id)
			return
	check(false, "Invalid/unreachable " + id)


func _open(preset: StringName, duo := false) -> void:
	check(mode.start({"preset": preset, "local_co_op": duo, "editor": false}), "Start " + preset)
	kitchen = mode.world
	kitchen.set_physics_process(false)
	await physics_frame
	check(kitchen.state.practice and kitchen.state.phase == State.Phase.RUNNING, "Running unbounded sandbox")
	check(kitchen.state.rules.validation_error().is_empty(), "Canonical rules valid")
	check(kitchen.state.orders.size() == kitchen.state.rules.recipes.size(), "Every selectable recipe open")
	check(kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock == 0, "Native unlimited plates")
	check(kitchen.stations.size() == kitchen.state.slots.size(), "Station registry exact")
	mode._update_overlay()
	check(mode._hud is HUD and mode._hud.scene_file_path == "res://ui/gameplay_hud.tscn", "Reuses campaign HUD scene")
	check(mode._hud.visible and mode._hud.players[0].visible and mode._hud.players[1].visible == duo, "Independent active player cards")
	check(not mode._hud.orders.visible and not mode._hud.bottom.get_node("TimeBadge").visible and not mode._hud.bottom.get_node("ScoreBadge").visible,
		"No timed orders, score or countdown in sandbox")
	var pass_station: Node3D = kitchen.stations[&"pass"]
	check(pass_station.basis.z.is_equal_approx(Vector3.FORWARD), "Default south-edge pass faces inward -Z")
	check((-pass_station.basis.z).is_equal_approx(Vector3.BACK), "Pass dispatch points outward +Z")
	# Walk a connected, fine-grained grid of floor positions, using the kitchen
	# collision-aware clear query and native station reach checks.
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	var points: Array[Vector3] = []
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var pos := Vector3(cell.x * .295, 0, cell.y * .295)
		points.append(pos)
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if seen.has(next) or absf(next.x * .295) > kitchen.bounds.x - .4 or absf(next.y * .295) > kitchen.bounds.y - .4:
				continue
			seen[next] = true
			if kitchen.flight._clear(Vector3(next.x * .295, 0, next.y * .295)):
				queue.append(next)
	for station in kitchen.stations.values():
		var reachable := false
		for p in points:
			if station.horizontal_offset(p).length() <= Kitchen.REACH:
				reachable = true
				break
		check(reachable, "Connected floor reaches " + station.station_id)


func _sashimi(item: State.Item, dish: State.Item) -> void:
	var s := kitchen.state
	use(_stock(item))
	use(&"board_1", s.rules.chop_time)
	use(&"board_1")
	# Put the cut ingredient onto the board, then fetch a plate and combine.
	use(&"board_1")
	use(&"plates")
	use(&"board_1")
	check(s.held_item(1) == dish, "Correct sashimi plate")
	use(&"pass")
	check(s.phase == State.Phase.RUNNING and s.score == 0, "Dish serving does not close or score")


func _editor_roundtrip() -> void:
	check(mode.start({"preset":&"fresh", "editor":true, "local_co_op":false}), "Open actual editor")
	var editor = mode.editor
	check(mode.edit_mode and mode.world.shift_paused and editor.visible and not mode.world.cooks[1].visible, "Preview is isolated and no chef/timer runs")
	check(not mode._hud.visible, "Player HUD hidden in layout editing")
	editor._grid_projection.clear()
	check(editor._update_grid_projection() and not editor._update_grid_projection(), "Grid projects once for an unchanged camera")
	var old_camera_position: Vector3 = mode.world.camera.position
	mode.world.camera.position.x += .5
	check(editor._update_grid_projection() and not editor._update_grid_projection(), "Grid follows camera motion, stops at rest")
	mode.world.camera.position = old_camera_position
	check(editor._update_grid_projection(), "Grid redraw on returning to original camera")
	var labels: Font = editor._status.get_theme_font("font")
	for char in "仅件作删坊尝布持撤操支旋替档消添留称编自该谱辑销除":
		check(labels.has_char(char.unicode_at(0)), "Shared font covers former editor supplement: " + char)
	var n: int = mode.layout.size()
	check(editor.select_cell(Vector2i(1,3)), "Select existing cutting board")
	check(editor.select_cell(Vector2i(1,2)), "Move board to free tile")
	check(mode.world.stations[&"board_1"].position.distance_to(Layout.point(Vector2i(1,2))) < .001, "Real station preview moves")
	editor.undo()
	check(mode.world.stations[&"board_1"].position.distance_to(Layout.point(Vector2i(1,3))) < .001, "Undo real board move")
	editor.redo()
	check(mode.world.stations[&"board_1"].position.distance_to(Layout.point(Vector2i(1,2))) < .001, "Redo real board move")
	var recovered := Layout.load_named("recent", draft_directory)
	check(not recovered.is_empty() and recovered.private_sync == false and recovered.stations == mode.layout, "Recovery draft saves actual layout without cloud preference")
	check(sync_events == 0, "Draft changes never emit named save/sync signal")
	editor.rotate_selected()
	check(int(mode.layout[editor.selected].turn) == 1 and absf(mode.world.stations[&"board_1"].rotation.y - PI/2) < .001, "Rotate updates real preview")
	editor.undo()
	check(is_zero_approx(mode.world.stations[&"board_1"].rotation.y), "Undo real rotation")
	editor.redo()
	check(absf(mode.world.stations[&"board_1"].rotation.y - PI/2) < .001, "Redo real rotation")
	check(not editor.add_at("counter",0,Vector2i(1,2)), "Occupancy blocks overlapping placement")
	check(not editor.add_at("counter",0,Vector2i(5,4)), "Reserved spawn rejects station")
	check(not editor.add_at("unknown",0,Vector2i(0,3)), "Unknown station rejected")
	check(editor.add_at("counter",0,Vector2i(0,3)), "Add real counter")
	check(mode.layout.size() == n+1 and mode.world.stations.size() == n+1, "Add updates both layout and 3D preview")
	editor.delete_selected()
	check(mode.layout.size() == n and mode.world.stations.size() == n, "Delete updates both layout and 3D preview")
	editor.undo()
	check(mode.layout.size() == n+1 and mode.world.stations.size() == n+1, "Undo recreates deleted component")
	editor.redo()
	check(mode.layout.size() == n and mode.world.stations.size() == n, "Redo removes component again")
	editor._fill_palette(1)
	check(editor.palette.size() == Presets.all_stocks().size() and editor.palette[0].type in ["crate","catch"], "Filtered ingredient picker")
	editor._fill_palette(0)
	check(editor.palette.size() == Presets.TYPES.size()-2 and editor.palette[0].stock == 0, "Filtered workstation picker")
	check(editor.add_at("crate",Item.POTATO,Vector2i(0,3)), "Add ingredient crate from another workbench")
	check(editor.add_at("fryer",0,Vector2i(0,5)), "Add matching appliance")
	var masks := []
	for recipe in Presets.available_recipes(mode.layout):
		masks.append(recipe.components)
	check(State.Recipe.FRIES in masks, "Recipe availability follows edited ingredients/equipment")
	var edited: Array = mode.layout.duplicate(true)
	editor.play_requested.emit(edited)
	check(not mode.edit_mode and mode.world.stations.size() == n+2, "Editor play uses edited world")
	mode.edit_current_layout()
	check(mode.edit_mode and mode.layout == edited and not editor.edits.past.is_empty(), "Return to editor preserves layout and history")
	editor.undo()
	check(mode.layout.size() == n+1, "Undo persists across play")
	editor.redo()
	check(mode.layout == edited, "Redo restores exact edited layout")
	editor.undo()
	check(editor.add_at("fryer",0,Vector2i(0,5)), "Branch edit after undo")
	check(editor.edits.future.is_empty(), "New edit clears redo branch")
	var invalid: Array = mode.layout.duplicate(true)
	for i in range(invalid.size()-1,-1,-1):
		if invalid[i].type == "pass":
			invalid.remove_at(i)
	check(not Presets.cooking_error(invalid).is_empty() and not mode.start({"preset":&"fresh", "layout":invalid, "editor":false}), "Reject starting kitchen without serving counter")
	check(not Layout.valid_name("../breakout") and not Layout.valid_name("a/b") and Layout.valid_name("我的厨房-1"), "Safe local file names")
	var dir := "user://free_kitchen_qa_%d" % Time.get_ticks_usec()
	check(Layout.save_named("layout_qa", &"fresh", mode.layout, dir) == OK, "Save local layout")
	var saved := Layout.load_named("layout_qa", dir)
	check(not saved.is_empty() and saved.get("private_sync") == true and int(saved.get("revision",0)) == 1, "Local readback and private-sync default metadata")
	check(Layout.save_named("layout_qa", &"fresh", mode.layout, dir) == OK, "Resave same layout")
	var same := Layout.load_named("layout_qa", dir)
	check(saved.get("layout_id") == same.get("layout_id") and same.get("revision") == saved.get("revision") and same.get("content_hash") == saved.get("content_hash"), "Same content idempotent")
	check(Layout.save_named("layout_qa", &"fresh", mode.layout, dir, false) == OK, "Save private-sync opt-out")
	var changed := Layout.load_named("layout_qa", dir)
	check(changed.get("layout_id") == saved.get("layout_id") and int(changed.get("revision",0)) == 2 and changed.get("private_sync") == false, "Stable ID increment revision only on changed content")
	check(Layout.names(dir) == PackedStringArray(["layout_qa"]), "List local named layout")
	check(Presets.validate(changed.get("stations",[])).is_empty(), "Loaded named layout validates")
	check(mode.start({"preset":&"fresh","layout":changed.get("stations",[]),"editor":true}), "Load actual editor from saved layout")
	check(mode.editor.draft.size() == n+2 and mode.world.stations.has(&"board_1"), "Loaded world has edited layout")
	check(mode.start({"preset":&"fresh","layout":mode.layout,"editor":false}), "Directly play edited layout")
	kitchen = mode.world
	kitchen.set_physics_process(false)
	await physics_frame
	check(kitchen.stations[&"board_1"].position.distance_to(Layout.point(Vector2i(1,2))) < .001, "Playable kitchen retains board move")
	_sashimi(Item.FISH, Item.FISH_PLATE)
	check(kitchen.state.served == 1, "Native cooking works on edited layout")
	check(Layout.delete_named("layout_qa", dir) == OK and Layout.names(dir).is_empty(), "Delete named save only")
	DirAccess.remove_absolute(dir)


func _run() -> void:
	mode = Mode.instantiate()
	mode.recovery_directory = draft_directory
	mode.layout_saved.connect(func(_record): sync_events += 1)
	check(mode.start({"preset": &"fresh", "editor": false}), "Pre-tree config")
	root.add_child(mode)
	await process_frame
	await _open(&"fresh")
	_sashimi(Item.FISH, Item.FISH_PLATE)
	_sashimi(Item.SHRIMP, Item.SHRIMP_PLATE)
	_sashimi(Item.FISH, Item.FISH_PLATE)
	check(kitchen.state.served == 3 and kitchen.state.served_by_recipe.size() == 2, "Repeatable two distinct dishes")
	kitchen.advance_work(1800.0, {})
	check(kitchen.state.phase == State.Phase.RUNNING and kitchen.state.elapsed > kitchen.state.rules.duration, "No countdown or expiry after 30 minutes")
	check(kitchen.state.orders.size() == kitchen.state.rules.recipes.size() and kitchen.state.missed == 0, "No expired tickets")
	mode.reset_kitchen()
	check(kitchen.state.served == 0 and kitchen.state.held_item(1) == Item.EMPTY, "Reset local state")
	check(not mode.start({"preset": "invalid"}), "Reject invalid preset gracefully")
	check(mode.start({"preset": &"fresh", "local_co_op": true, "editor": false, "touch": true}), "Actual touch sandbox opened")
	mode.world.set_physics_process(false)
	mode._update_overlay()
	check(is_instance_valid(mode.touch) and mode._hud.players[0].get_node("HeldItem").get_theme_font_size("font_size") == 19, "Canonical mobile HUD typography")
	check(mode._hud.players[0].get_node("InteractionHint").text == "Move to a station and tap Use" or mode._hud.players[0].get_node("InteractionHint").text == "移动到厨具，点击交互", "P1 touch hint")
	check("Arrows" in mode._hud.players[1].get_node("InteractionHint").text, "P2 retains real keyboard hint")
	mode.touch_enabled = false
	await _open(&"bistro")
	var s := kitchen.state
	use(_stock(Item.POTATO))
	use(&"board_1", s.rules.chop_time)
	use(&"board_1")
	use(&"fryer")
	kitchen.advance_work(s.rules.cook_time + .001, {})
	use(&"plates")
	use(&"fryer")
	check(s.held_item(1) == Item.FRIES_DISH, "Chop, fry and plate native fries")
	use(&"pass")
	check(s.served == 1, "Fries served")
	await _open(&"seafood", true)
	# Dedicated seafood appliances must be the campaign's same native scenes,
	# with original one-cell collision/reach, item anchors and rule IDs.
	for pair in [[&"rinse", State.Kind.RINSE], [&"steam", State.Kind.STEAM], [&"soup", State.Kind.SOUP], [&"grill", State.Kind.SEAFOOD_GRILL]]:
		var station: Kitchen.Station = kitchen.stations[pair[0]]
		check(station.scene_file_path == "res://kitchen/components/seafood_floor_%s.tscn" % pair[0], "Uses campaign floor fixture " + pair[0])
		check(station.kind == pair[1] and station.reach_size == Vector2(1.18,1.18), "Preserves appliance kind and reach " + pair[0])
		check((station.get_node("Collision").shape as BoxShape3D).size.is_equal_approx(Vector3(1.18,.816,1.18)), "One-cell collision " + pair[0])
	s = kitchen.state
	check(kitchen.actor_ids == [1, 2], "Existing local two-player controller")
	use(_stock(Item.DIRTY_LOBSTER), 0.0, 2)
	check(s.held_item(2) == Item.DIRTY_LOBSTER, "Actor 2 catches lobster")
	# Actual second chef's held lobster and facing target feed the same
	# Presenter as cooperative mode; P1 remains separate.
	for actor in [1, 2]:
		kitchen.focused[actor] = kitchen.target_for(kitchen.cooks[actor])
	mode._update_overlay()
	var expected := Presenter.new().hud_view(s, kitchen.focused, kitchen.shift_paused, true)
	for i in 2:
		var panel: Panel = mode._hud.players[i]
		var expected_hint: String = expected.hints[i]
		if i == 0 and is_instance_valid(mode.touch) and "WASD" in expected_hint:
			expected_hint = mode._t("移动到厨具，点击交互", "Move to a station and tap Use")
		check(panel.get_node("HeldItem").text == expected.held[i] and panel.get_node("InteractionHint").text == expected_hint,
			"Player %d shows canonical held item and target hint" % (i+1))
	check(expected.held[0] != expected.held[1], "Actual player states remain separate")
	check(not s.can_use(2, &"steam"), "Dirty lobster cannot skip rinse")
	use(&"rinse", 0.0, 2)
	use(&"rinse", State.RINSE_TIME, 2)
	use(&"rinse", 0.0, 2)
	check(s.held_item(2) == Item.LOBSTER_RAW, "Clean lobster")
	use(&"steam", 0.0, 2)
	kitchen.advance_work(s.rules.steam_time + .001, {})
	use(&"plates", 0.0, 2)
	use(&"steam", 0.0, 2)
	check(s.held_item(2) == Item.STEAMED_LOBSTER_DISH, "Steam + plate lobster")
	use(&"pass", 0.0, 2)
	check(s.served == 1, "Actor 2 served")
	await _editor_roundtrip()
	var events := []
	mode.finished.connect(func(summary: Dictionary): events.append(summary))
	mode.back_requested.connect(func(): events.append("back"))
	mode.leave()
	check(events.size() == 2 and events[0].get("mode") == "free_kitchen" and events[0].get("completed") == 1 and events[1] == "back", "Integration summary and return signal")
	check(mode.world == null, "World detached on leave")
	mode.queue_free()
	await process_frame
	var restored = Mode.instantiate()
	restored.recovery_directory = draft_directory
	root.add_child(restored)
	await process_frame
	var recovered := Layout.load_named("recent", draft_directory)
	check(restored.edit_mode and restored.layout == recovered.stations and restored.world.stations.size() == recovered.stations.size(), "New instance restores latest local draft")
	check(restored.editor.edits.past.is_empty(), "A new session doesn't restore stale undo stack")
	restored.queue_free()
	await process_frame
	check(Layout.delete_named("recent", draft_directory) == OK, "Cleanup isolated recovery draft")
	DirAccess.remove_absolute(draft_directory)
	print("FREE_KITCHEN: %d checks, %d failures" % [checks, failed])
	quit(int(failed > 0))
