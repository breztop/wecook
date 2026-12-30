extends RefCounted

const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const View := preload("res://kitchen/world/kitchen_item_view.gd")
const Item := View.Item
const SMALL_PROP_SIZE := 0.6


# Select only decorative subtrees. A later kitchen can reuse all the same
# source scenes without inheriting this shadow or batching policy.
static func prepare(kitchen: Node3D, stations: Dictionary) -> Dictionary[int, PackedScene]:
	var portions: Dictionary[int, PackedScene] = {}
	var folder := kitchen.scene_file_path.get_base_dir().get_file()
	var number := folder.trim_prefix("level_").to_int()
	if number < 1 or number > 47 or folder != "level_%02d" % number or not Batch.enabled():
		return portions

	var world := kitchen.get_node("World")
	# Tutorial scenery is the same original playable pier / tea house / sushi street.
	if number in [45,46,47]:number={45:1,46:3,47:2}[number]
	# Keep L28's tide platforms separate, and only batch rigid decoration.
	# Later environments keep their existing shadows and food templates.
	if number >= 28:
		_late_scenery(world, number)
		return portions
	match number:
		1, 2, 3:
			for branch in ["Interior", "Street", "Decor", "Foreground", "Skyline", "Props", "FloorTrim"]:
				var region := world.get_node_or_null(branch) as Node3D
				if region:
					_small_shadows(region)
					# The wider static pier batches repeated building faces;
					# station bodies and animated food remain outside the batch.
					if folder in ["level_01", "level_45"]:
						Batch.batch_region(region, 6.0, 3, true)
					else:
						Batch.batch_region(region, 4.0)
		4:
			var market := world.get_node("Motion/Scenery")
			_small_shadows(market)
			market.batch_details(8.0)
		5, 6:
			for branch in ["Landscape", "Props", "Foreground", "Silhouette"]:
				_small_shadows(world.get_node(branch))
		7, 8, 16:
			return portions # These level scripts batch their own moving parts.
		9:
			for deck in ["PrepShip", "Galley", "Terrace"]:
				world.get_node("Motion/" + deck).art.batch_details(0.0)
		19:
			var road: Node3D = world.get_node("Motion/Platform0").art
			# Thin painted markings sit directly on the road surface.
			for stripe in road.get_children():
				if stripe is MeshInstance3D and stripe.mesh is BoxMesh and stripe.scale.y < 0.03:
					stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			road.batch_details(6.0)
		11:
			var gorge := world.get_node("Motion/Scenery")
			# Apply the existing small-prop shadow policy before grouping.
			_small_shadows(gorge)
			gorge.art.batch_details(4.0)
		13:
			var canal := world.get_node("Motion/Scenery")
			_small_shadows(canal)
			# Older published canal scenes keep the default small-shadow policy.
			if canal.has_method("batch_fixed"):
				canal.batch_fixed()
		10, 12, 17, 18, 20:
			var scenery := world.get_node("Motion/Scenery")
			_small_shadows(scenery)
			scenery.bank.batch_details(4.0)
			scenery.art.batch_details(3.0)
		21:
			_small_shadows(world.get_node("Motion/Harbor"))
		22, 23:
			var harbor = world.get_node("Motion/Harbor")
			_small_shadows(harbor)
			# Animated boats, buoys and fish are children outside the static art.
			Batch.batch_region(harbor.art, 6.0, 3, true)
		24, 25, 26:
			var coast := world.get_node("Motion/CoastalScenery") as Node3D
			_small_shadows(coast)
			Batch.batch_region(coast, 6.0, 3)
		27:
			var beach := world.get_node("Scenery") as Node3D
			_small_shadows(beach)
			Batch.batch_region(beach, 6.0, 3, true)
		_:
			_small_shadows(world.get_node("Motion/Scenery"))

	if number >= 21:
		for station in stations.values():
			var item: int = station.crate_item
			if item in [Item.DIRTY_CRAB, Item.DIRTY_LOBSTER] and not portions.has(item):
				portions[item] = _shell_scene(View.food_scene(item))
	return portions


static func _late_scenery(world: Node, number: int) -> void:
	match number:
		28:
			# Each tide branch still moves/hides as its original parent.
			for name in ["FinaleHarbour", "LeftScenery", "RightScenery"]:
				Batch.batch_region(world.get_node("Motion/" + name), 6.0, 3)
		29, 30:
			# Keep river water, clouds, lights and moving floors unchanged.
			var scenery = world.get_node("Motion/Scenery")
			Batch.batch_region(scenery.bank, 4.0, 3)
		36:
			var scenery = world.get_node("Motion/Scenery")
			Batch.batch_region(scenery.bank, 12.0, 2, true)
		32, 33, 35:
			var landscape = world.get_node("Motion/Scenery")
			Batch.batch_region(landscape.art, 8.0, 2, true)
			# The water shader and moving decks are excluded by material or subtree.
		31, 34:
			# The generated clouds are separate children and move every tick.
			# Only the authored skyline is static.
			for child in world.get_node("Motion/Scenery").sky.get_children():
				if child.scene_file_path == "res://levels/shared/skyline.tscn":
					Batch.batch_region(child, 6.0, 3)
		37:
			Batch.batch_region(world.get_node("Motion/BakeryStreet"), 6.0, 3)
		38, 39, 40, 41, 42:
			Batch.batch_region(world.get_node("Motion/BakeryStreet"), 12.0, 2, true)


static func _small_shadows(region: Node) -> void:
	for mesh in region.find_children("*", "GeometryInstance3D", true, false):
		if not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D):
			continue
		if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not mesh.visible:
			continue
		var size: Vector3 = mesh.global_basis.get_scale().abs() * mesh.get_aabb().size
		if size[size.max_axis_index()] <= SMALL_PROP_SIZE:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Build one local template per species. Only sediment is rigid relative to
# the rig. Keep its animated limbs and all transforms from the original scene.
static func _shell_scene(source: PackedScene) -> PackedScene:
	var model := source.instantiate() as Node3D
	var rig := model.get_node_or_null("Rig") as Node3D
	if not rig:
		model.free()
		return source
	var patches := rig.find_children("Sediment*", "Node3D", false, false)
	if patches.is_empty():
		model.free()
		return source
	var groups := {}
	for patch in patches:
		for part in patch.get_children():
			if not part is MeshInstance3D or part.get_child_count() or part.get_script():
				model.free()
				return source
			var key := [part.mesh, part.material_override]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(patch.transform * part.transform)
	for patch in patches:
		patch.free()
	for key in groups:
		var transforms: Array = groups[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = key[0]
		multi.instance_count = transforms.size()
		for i in transforms.size():
			multi.set_instance_transform(i, transforms[i])
		var batch := MultiMeshInstance3D.new()
		batch.name = "SedimentBatch%d" % rig.get_child_count()
		batch.multimesh = multi
		batch.material_override = key[1]
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(batch)
		batch.owner = model
	var packed := PackedScene.new()
	var error := packed.pack(model)
	model.free()
	return packed if error == OK else source
