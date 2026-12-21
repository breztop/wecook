extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State

var game: Game
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.record_path = "user://test_model_first.cfg"
	game.level_02_record_path = "user://test_model_second.cfg"
	game.campaign_path = ""
	root.add_child(game)
	if DisplayServer.get_name()=="headless":
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	await process_frame
	_check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "home stage")
	_check_controls(game.page)
	await _capture("home")
	_click(game.page.get_node("Briefing/Multiplayer").get_global_rect().get_center())
	await process_frame
	_check(root.get_camera_3d() == game.page.get_node("Stage/Camera"), "lobby stage")
	_check_controls(game.page)
	await _capture("lobby")
	_click(game.page.get_node("Back").get_global_rect().get_center())
	_click(game.page.get_node("Briefing/Play").get_global_rect().get_center())
	await process_frame
	var route := game.page.get_node("Route")
	_check(root.get_camera_3d() == route.camera, "map camera is active")
	_check(route.wheels.size() == 4, "assembled van")
	_check(game.page.details.get_rect().end.y <= game.page.record.position.y, "briefing fits")
	_check_controls(game.page)
	await _capture("map")
	if "--world" in OS.get_cmdline_user_args():
		# Pull away from the first flag and capture the unobstructed terrain.
		route.target = route.Layout.CENTERS[0]
		await create_timer(1.2).timeout
		_check(game.page.selected == -1, "clear flag preview")
		await _capture("terrain")
		game.page.park(0)
		game.page._toggle()
		await create_timer(1.5).timeout
		await _capture("overview")
		if "--map-only" in OS.get_cmdline_user_args():
			game.page._toggle()
			game.campaign.gates = 3
			game.campaign.stars = PackedInt32Array([3, 2, 2, 3, 0, 0, 0, 0, 0, 0])
			route.refresh(game.campaign)
			route.target = route.Layout.middle(1)
			await create_timer(1.3).timeout
			await _capture("bridge")
			game.campaign.gates = 15
			game.campaign.stars = PackedInt32Array([3, 2, 2, 3, 3, 1, 3, 2, 3, 0])
			route.refresh(game.campaign)
			for region in range(1, 5):
				route.park(region * 2)
				route.target = route.Layout.CENTERS[region]
				await create_timer(1.2).timeout
				await _capture("region_%02d" % (region + 1))
			print("world capture checks: %d failures" % errors)
			quit(int(errors != 0))
			return
		game.page._toggle()
	game.campaign.stars[0] = 3
	game.campaign.stars[1] = 3
	game.campaign.gates = 1
	Input.action_press("move_right")
	await create_timer(1.08).timeout
	Input.action_release("move_right")
	await create_timer(0.4).timeout
	_check(game.page.selected == 1, "drive to second flag")
	game.page.park(0)
	game.campaign.stars.fill(3)
	game.campaign.gates = 15
	for i in Game.Catalog.NAMES.size():
		if i > 0:
			_click(game.page.get_node("Briefing/Play").get_global_rect().get_center())
		game._select_level(i)
		_click(game.page.get_node("Briefing/CoOp").get_global_rect().get_center())
		await process_frame
		var kitchen := game.kitchen
		_check(kitchen.camera == root.get_camera_3d(), "game camera active")
		_check(kitchen.has_node("World/Interior") if i<3 else kitchen.has_node("World/Motion"), "level theme")
		_check(kitchen.cooks[1].model.scene_file_path != kitchen.cooks[2].model.scene_file_path, "distinct chefs")
		for station in kitchen.stations.values():
			var props: Array[Node] = station.get_node("Visual").get_children()
			if station.kind == State.Kind.DRAIN:
				var sink := kitchen.stations[&"sink"]
				_check(sink.to_local(station.global_position).is_equal_approx(Vector3(1.18, 0, 0)), "drain aligned with sink")
				_check(props.is_empty(), "shared wash cabinet has no second counter")
				var body: MeshInstance3D = sink.get_node("Visual/Fixture/WashCabinet")
				var span := body.get_aabb().size
				_check(absf(span.x - 2.36) < 0.01 and absf(span.z - 1.18) < 0.01, "two-cell wash unit")
			else:
				_check(not props.is_empty() and props[0].scene_file_path.ends_with(".glb"), station.station_label)
			if station.kind == State.Kind.TRASH:
				_check(station.lid != null and station.pedal != null, "pedal bin pivots")
			var point := kitchen.camera.unproject_position(station.title.global_position)
			_check(Rect2(40, 98,root.get_visible_rect().size.x-80,root.get_visible_rect().size.y-180).has_point(point), "visible station " + str(point))
		_check_controls(game.hud)
		await _capture("kitchen_%02d" % (i + 1))
		kitchen.set_view(1)
		await _capture("follow_%02d"%(i+1))
		kitchen.change_zoom(3-kitchen.zoom_index)
		_check(kitchen.camera.position.is_equal_approx(kitchen._overview),"zoom overview")
		kitchen.set_view(0)
		var hand := kitchen.cooks[1].hand_view
		for item in State.Item.values():
			hand.show_item(item)
			var count := 0 if item == State.Item.EMPTY else (3 if item == State.Item.PLATED_DUO else 1)
			_check(hand.get_child_count() >= count, "model parts for " + State.ITEM_NAMES[item])
			for part in hand.get_children():
				_check(part.scene_file_path.ends_with(".glb"), "imported prop")
		hand.show_item(State.Item.EMPTY)
		var head := kitchen.cooks[1].model.get_node("Head")
		var idle_angle: float = head.rotation.x
		Input.action_press("move_left")
		await create_timer(0.2).timeout
		Input.action_release("move_left")
		_check(head.rotation.x > idle_angle + 0.075, "moving chef")
		_click(game.hud.top.get_node("Pause").get_global_rect().get_center())
		_check(kitchen.shift_paused, "pause button")
		_check_controls(game.page)
		var pose: Transform3D = head.global_transform
		await create_timer(0.1).timeout
		_check(head.global_transform.is_equal_approx(pose), "paused pose")
		_click(game.page.get_node("Dialog/Leave").get_global_rect().get_center())
		await process_frame
	print("model checks: %d failures" % errors)
	quit(int(errors != 0))


func _click(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _check_controls(page: Control) -> void:
	for node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		var bounds := control.get_global_rect()
		_check(root.get_visible_rect().grow(1).encloses(bounds), "%s outside screen %s" % [node.get_path(), bounds])
		if node is Label and node.get_parent() is Panel:
			_check(node.get_parent().get_global_rect().grow(1).encloses(bounds),
					"%s outside panel %s" % [node.get_path(), bounds])


func _capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if "--world" in OS.get_cmdline_user_args():
		label = "world_" + label
	var target := ProjectSettings.globalize_path("res://../build/" + label + ".png")
	_check(frame.save_png(target) == OK, "save " + target)


func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		errors += 1
