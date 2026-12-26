extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State
const Ingredients := preload("res://ui/ingredient_icons.gd")

var game: Game
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for raw in State.RAW:
		_check(Ingredients.for_item(raw) != null, "stock icon " + State.ITEM_NAMES[raw])
	for recipe in State.Recipe.VALID:
		var matched := 0
		for mask in Ingredients.PARTS:
			if mask & recipe:
				matched |= mask & recipe
		_check(matched == recipe, "order ingredients cover recipe %d" % recipe)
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
		if i == 2:
			var start := kitchen.stations[&"hatch_2"]
			var end := kitchen.stations[&"hatch"]
			_check(start.pass_section == 1 and end.pass_section == 2, "tea house pass order")
			_check(start.to_local(end.global_position).is_equal_approx(Vector3.RIGHT * 1.18), "pass spans both cells")
			_check(start.basis.z.dot(Vector3.RIGHT) > 0.99 and end.basis.z.dot(Vector3.RIGHT) > 0.99,
					"tea house pass faces the kitchen")
		_check(kitchen.stations.has(&"returns") == (i >= 2), "manual wash levels have a return")
		var visible_plates := 0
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
			if station.kind == State.Kind.CRATE and not station.custom_crate_trim:
				var badge := station.trim.get_node("IngredientBadge") as Sprite3D
				_check(badge.texture == Ingredients.RAW[station.crate_item], "crate matches icon")
			if station.kind == State.Kind.CRATE:
				if station.crate_item == State.Item.SHRIMP:
					_check(station.item_view.get_child_count() == 1 and station.item_view.get_child(0).scene_file_path ==
							Game.Kitchen.Cook.ItemView.FOOD[State.Item.SHRIMP].resource_path, "shared raw prawn")
				if station.crate_item in [State.Item.SHRIMP, State.Item.CHICKEN, State.Item.BEEF, State.Item.RICE, State.Item.NORI]:
					var stock := Game.Kitchen.Cook.ItemView.model_bounds(station.item_view)
					_check(stock.size.x > 0.8 and stock.size.x < 1.06 and stock.size.z < 1.06, "stock fits tray")
			if station.kind == State.Kind.TRASH:
				_check(not station.has_node("Visual/Fixture/Lid"), "lidless bin")
			if station.kind == State.Kind.PLATES:
				visible_plates += station.item_view.get_child_count()
			var point := kitchen.camera.unproject_position(station.title.global_position)
			_check(Rect2(40, 98,root.get_visible_rect().size.x-80,root.get_visible_rect().size.y-180).has_point(point), "visible station " + str(point))
		_check(visible_plates == kitchen.state.rules.plate_stock, "rack meshes match stock")
		_check_controls(game.hud)
		await _capture("kitchen_%02d" % (i + 1))
		kitchen.set_view(1)
		await _capture("follow_%02d"%(i+1))
		kitchen.change_zoom(3-kitchen.zoom_index)
		_check(kitchen.camera.position.is_equal_approx(kitchen._overview),"zoom overview")
		kitchen.set_view(0)
		var hand := kitchen.cooks[1].hand_view
		if i == 0:
			var pot_view := Game.Kitchen.Cook.ItemView.new()
			root.add_child(pot_view)
			for raw in State.BOILING:
				pot_view.show_item(raw)
				pot_view.show_item(State.BOILING[raw])
				var cover := pot_view.find_child("K_POT_lid", true, false) as Node3D
				_check(is_zero_approx(cover.rotation.x), "start opening from closed")
				await create_timer(0.3).timeout
				_check(cover.rotation.x > PI / 2, "lid opens after cooking")
			pot_view.queue_free()
		for item in State.Item.values():
			hand.show_item(item)
			if i == 0:
				_check_serving(hand, item)
			var count := 0 if item == State.Item.EMPTY else (3 if item == State.Item.PLATED_DUO else 1)
			_check(hand.get_child_count() >= count, "model parts for " + State.ITEM_NAMES[item])
			if item in State.POTS:
				var lid := hand.find_child("K_POT_lid", true, false) as Node3D
				_check(lid != null and lid.visible == (item != State.Item.POT), "lid on loaded pot")
				if item in State.BOILING:
					_check(is_zero_approx(lid.rotation.x) and hand.get_child_count() == 1, "closed pot")
				elif item != State.Item.POT:
					_check(hand.get_child_count() > 1, "visible pot contents")
					hand.show_item(State.Item.EMPTY)
					hand.show_item(item)
					lid = hand.find_child("K_POT_lid", true, false)
					_check(lid.rotation.x > PI / 2, "lifted cooked pot stays open")
			if item in State.BURNT:
				_check(hand.get_child(-1).scene_file_path == Game.Kitchen.Cook.ItemView.FOOD[State.Item.BURNT].resource_path, "shared burnt food")
			if item in State.SKILLETS:
				_check(hand.get_child(0).scene_file_path.ends_with("K_PAN.glb"), "carry skillet with food")
			if item == State.Item.NORI:
				_check(hand.get_child_count() == 3, "layered nori")
			for part in hand.get_children():
				_check((ResourceLoader.exists(part.scene_file_path, "PackedScene") and not part.find_children("*", "MeshInstance3D", true, false).is_empty()), "renderable model prop")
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


func _check_serving(view: Node3D, item: State.Item) -> void:
	var meshes := view.find_children("*", "MeshInstance3D", true, false)
	var local := view.global_transform.affine_inverse()
	var combined := AABB()
	# A legacy composed dish has one parent containing separately reused food
	# meshes and a shared plate. Validate the whole food portion, not each garnish.
	var composed := view.get_child_count() == 1 and view.get_child(0).scene_file_path.ends_with(".tscn") and view.get_child(0).scene_file_path.begins_with("res://assets/dishes/") and view.get_child(0).scene_file_path.get_base_dir().get_file() in ["burger", "burrito", "fried", "pasta", "salad", "sushi"]
	if composed:
		var serving := AABB()
		var plate_found := false
		for mesh in meshes:
			var box: AABB = local * mesh.global_transform * mesh.get_aabb()
			var plate := false
			var piece: Node = mesh
			while piece != view:
				if piece.scene_file_path.ends_with("/porcelain_rim_plate.glb") or piece.scene_file_path.ends_with("/simple_burger_plate.glb"):
					plate = true
					break
				piece = piece.get_parent()
			if plate:
				plate_found = true
				if piece.scene_file_path.ends_with("/porcelain_rim_plate.glb"):
					_check(absf(maxf(box.size.x, box.size.z) - 0.765) < 0.01, "consistent shared plate diameter")
			else:
				serving = serving.merge(box) if serving.has_volume() else box
		_check(plate_found and serving.has_volume(), "shared plate and edible meshes")
		_check(maxf(serving.size.x, serving.size.z) >= 0.50 and maxf(serving.size.x, serving.size.z) <= 0.65, "composed serving size")
		if item == State.Item.SEAFOOD_PASTA_DISH:
			_check(serving.size.z >= 0.45 and serving.size.y >= 0.15, "composed seafood pasta nest")
		return
	for mesh in meshes:
		var bounds: AABB = local * mesh.global_transform * mesh.get_aabb()
		var span := maxf(bounds.size.x, bounds.size.z)
		if item in [State.Item.FISH, State.Item.SHRIMP, State.Item.CHICKEN, State.Item.BEEF]:
			_check(span >= 0.58 and span <= 0.68, "handheld protein size " + State.ITEM_NAMES[item])
		elif item == State.Item.PLATE or mesh.name == &"Porcelain":
			_check(absf(span - 0.765) < 0.01, "consistent plate diameter")
		elif mesh.name.ends_with("_content"):
			if item in State.CONTENTS or item in State.MIX.values():
				_check(span > 0.1 and span < 0.45, "individual topping fits mixing bowl")
			elif item in State.PLATE_ITEMS and view.get_child_count() > 1:
				# A partial plate can have two smaller portions side by side.
				combined = combined.merge(bounds) if combined.has_volume() else bounds
			elif item != State.Item.NORI_RICE:
				_check(span >= 0.50 and span <= 0.65, "serving size " + str(mesh.name))
		if item == State.Item.SEAFOOD_PASTA_DISH and mesh.name != &"Porcelain":
			_check(bounds.size.z >= 0.45 and bounds.size.y >= 0.15, "seafood pasta nest")
	if combined.has_volume():
		_check(combined.size.x <= 0.68 and combined.size.z <= 0.68, "partial serving fits the plate")
	if item in State.FULL_POTS:
		_check(view.get_child_count() == 2, "one cooked portion per pot")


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
