extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const View := preload("res://kitchen/world/kitchen_item_view.gd")
const Item := View.Item
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _room(number: int) -> Kitchen:
	var room: Kitchen = load("res://levels/level_%02d/kitchen.tscn" % number).instantiate()
	root.add_child(room)
	room.start_shift(true)
	return room


func _check_shell(room: Kitchen, item: int, optimized: bool) -> void:
	var hand := room.cooks[2].hand_view
	hand.show_item(item)
	var model = hand.get_child(0)
	check(not model.legs.is_empty() and not model.claws.is_empty(), "Missing animated limbs")
	model.animate_at(0.5)
	check(not model.roaming, "Carried seafood must stay in the hand")
	var batches = model.rig.find_children("SedimentBatch*", "MultiMeshInstance3D", false, false)
	check(room.portion_scenes.has(item) == optimized, "Unexpected kitchen template")
	if not optimized:
		check(batches.is_empty() and model.rig.has_node("Sediment0"), "Source scene changed")
		return
	var original := View.food_scene(item).instantiate()
	var expected := {}
	for patch in original.get_node("Rig").find_children("Sediment*", "Node3D", false, false):
		for part in patch.get_children():
			var key := [part.mesh, part.material_override]
			if not expected.has(key):
				expected[key] = []
			expected[key].append(patch.transform * part.transform)
	check(not expected.is_empty() and not model.rig.has_node("Sediment0"), "Duplicate or lost sediment")
	for batch in batches:
		var multi: MultiMesh = batch.multimesh
		var key := [multi.mesh, batch.material_override]
		var transforms: Array = expected.get(key, [])
		check(multi.instance_count == transforms.size(), "Wrong number of sediment pieces")
		# The dummy renderer always reads back identity transforms.
		if DisplayServer.get_name() != "headless":
			for i in mini(multi.instance_count, transforms.size()):
				check(multi.get_instance_transform(i).is_equal_approx(transforms[i]), "Misplaced sediment")
		expected.erase(key)
	check(expected.is_empty(), "Missing sediment material")
	original.free()


func _run() -> void:
	var enabled := Batch.enabled()
	var room := _room(15)
	var shuttle = room.motion.shuttle
	var batches = shuttle.art.find_children("*", "MultiMeshInstance3D", false, false)
	check((not batches.is_empty()) == enabled, "Unexpected mine cart batching")
	shuttle.seek(shuttle.dwell[0] + 1.0)
	check(shuttle.gates[0].visible and shuttle.get_node("Floor").collision_layer == 0, "Moving cart")
	shuttle.seek(0.0)
	check(not shuttle.gates[0].visible and shuttle.get_node("Floor").collision_layer == 1, "Docked cart")
	room.free()
	# Load both rooms in the same process to detect leaks through the shared food cache.
	for level in [27, 28]:
		room = _room(level)
		for item in [Item.DIRTY_CRAB, Item.DIRTY_LOBSTER]:
			_check_shell(room, item, enabled and level == 27)
		room.free()
	await process_frame
	print("KITCHEN_SCENERY enabled=", enabled, " failures=", failures)
	quit(int(failures > 0))
