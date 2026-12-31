extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const VisualCatalog := preload("res://kitchen/world/food_visual_catalog.gd")
const PLATE := preload("res://assets/equipment/containers/K_PLATE.glb")
const DIRTY := preload("res://assets/equipment/containers/K_PLATE_DIRTY.glb")
const SKILLET := preload("res://assets/equipment/utensils/K_PAN.glb")
const FOOD_PATHS := VisualCatalog.FOOD_PATHS

# Scene references belong to live kitchens, not the global script.
static var FOOD: Dictionary = {}
static var _scopes: Dictionary = {}
static var _fallback: Array[int] = []
static var _queue: Array[int] = []
static var _pending := -2
static var _tree: SceneTree
static var _handoff := 0
static var misses := 0
static var misses_by_id: Dictionary = {}

static func _scoped(id: int) -> bool:
	for wanted in _scopes.values():
		if id in wanted:
			return true
	return false

static func food_scene(id: int) -> PackedScene:
	if id in FOOD:
		return FOOD[id]
	if not _scoped(id):
		misses += 1
		misses_by_id[id] = misses_by_id.get(id, 0) + 1
		_fallback.erase(id)
		_fallback.append(id)
		while _fallback.size() > 10:
			FOOD.erase(_fallback.pop_front())
	var path: String = FOOD_PATHS[id]
	var scene: PackedScene
	if _pending != -2 and FOOD_PATHS[_pending] == path:
		scene = ResourceLoader.load_threaded_get(path)
		_pending = -2
	else:
		scene = load(path)
	FOOD[id] = scene
	return scene

static func _prune() -> void:
	for id in FOOD.keys():
		if not _scoped(id) and id not in _fallback:
			FOOD.erase(id)

static func begin_food_scope(scope: int, wanted: Dictionary) -> void:
	_scopes[scope] = wanted
	for id in wanted:
		_fallback.erase(id)
		food_scene(id)
	_handoff = 0
	_prune()

static func _connect(tree: SceneTree) -> void:
	_tree = tree
	if not tree.process_frame.is_connected(_warm_step):
		tree.process_frame.connect(_warm_step)

static func end_food_scope(scope: int, preview: bool, tree: SceneTree) -> void:
	_scopes.erase(scope)
	if _scopes.is_empty():
		_queue.clear()
		_fallback.clear()
		if preview and is_instance_valid(tree):
			_handoff = Time.get_ticks_msec()+350
			_connect(tree)
		else:
			_handoff = 0
			FOOD.clear()
	else:
		_prune()

static func warm_preview(scope: int, wanted: Dictionary, tree: SceneTree) -> void:
	_scopes[scope] = wanted
	for id in wanted:
		if not id in FOOD and not id in _queue and id != _pending:
			_queue.append(id)
	_connect(tree)

static func _warm_step() -> void:
	if _pending != -2:
		var path: String = FOOD_PATHS[_pending]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if scene and (_scoped(_pending) or Time.get_ticks_msec() < _handoff):
			FOOD[_pending] = scene
		_pending = -2
	while not _queue.is_empty():
		var id: int = _queue.pop_front()
		if id in FOOD or not _scoped(id):
			continue
		if ResourceLoader.load_threaded_request(FOOD_PATHS[id], "PackedScene") == OK:
			_pending = id
		return
	if _handoff > Time.get_ticks_msec():
		return
	if _scopes.is_empty():
		FOOD.clear()
	_handoff = 0
	if is_instance_valid(_tree) and _tree.process_frame.is_connected(_warm_step):
		_tree.process_frame.disconnect(_warm_step)

static func visual_plan(stocks: Array[int], rules: State.Rules, preview: bool) -> Dictionary:
	return VisualCatalog.visual_plan(stocks, rules, preview)

# Stock is fitted to the crate separately. Keep these factors local to loose food.
const PORTION_SCALE := VisualCatalog.PORTION_SCALE

@export var carried := false

var models: Dictionary[State.Item, PackedScene] = {}
var portion_scenes: Dictionary[int, PackedScene] = {}

# Optional shared storage for single portions moving between conveyor cells.
var portion_bins: Dictionary[State.Item, Node3D] = {}
var _displayed := Item.EMPTY
var _count := 0
var oven := false
const PIZZA_ID := VisualCatalog.PIZZA_ID

const BAKED := VisualCatalog.BAKED

func _pizza(item: State.Item) -> void:
	var plated := item in State.PLATE_ITEMS
	if plated:
		_place(PLATE, 2.55, Vector3.ZERO)
	var model := _place(food_scene(PIZZA_ID), 1.75 if oven else (1.9 if plated else 2.2), Vector3.UP * (.054 if plated else .018))
	var baked := item in BAKED
	var mask: int = BAKED.get(item, State.TRAYS.get(item, 0))
	model.get_node("Ball").visible = item == Item.DOUGH
	model.get_node("Tray").visible = not plated and item not in [Item.DOUGH, Item.CUT_DOUGH]
	model.get_node("Crust").visible = not baked and (bool(mask & 1) or item == Item.CUT_DOUGH)
	model.get_node("Golden").visible = baked
	model.get_node("Tomato").visible = bool(mask & 2)
	model.get_node("Cheese").visible = not baked and bool(mask & 4)
	model.get_node("Baked").visible = baked
	model.get_node("Sausage").visible = bool(mask & 8)
	model.get_node("Chicken").visible = bool(mask & 16)
	model.get_node("Char").visible = item == Item.BURNT_TRAY


# Presentation only: move newly displayed meshes from the confirmed
# source, never the logical ItemAnchor or station interaction position.
func glide_from(source: Vector3, max_distance := .62, seconds := .16) -> void:
	var offset := (global_basis.inverse() * (source - global_position)).limit_length(max_distance)
	for child in get_children():
		if child is not Node3D: continue
		var end: Vector3 = child.position
		child.position = end + offset + Vector3.UP * .08
		var tween := child.create_tween()
		tween.tween_property(child,"position",end,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# One content renderer for actual kitchen slots, independent of the mode's
# scene, order rules or label/timer layout. A finite display cap is visual only.
func show_slot(slot: State.Slot, rack_count := -1, limit := 2147483647) -> void:
	match slot.kind:
		State.Kind.CRATE:
			show_stock(slot.stock)
		State.Kind.PLATES, State.Kind.DRAIN:
			var count := slot.stack if rack_count < 0 else rack_count
			show_item(Item.PLATE if slot.item==Item.EMPTY else slot.item,mini(count+int(slot.item!=Item.EMPTY),limit))
		State.Kind.RETURNS, State.Kind.SINK:
			show_item(Item.DIRTY_PLATES,mini(slot.stack,limit))
		_:
			show_item(slot.item,mini(maxi(slot.stack,1),limit))


func show_item(item: State.Item, count := 1) -> void:
	if item == _displayed and _count == count:
		return
	if _count > 0 and _displayed in portion_bins:
		get_child(0).reparent(portion_bins[_displayed], false)
	var was_boiling := _displayed in State.BOILING
	_displayed = item
	_count = count
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item in [Item.DOUGH, Item.CUT_DOUGH] or item in BAKED or State.on_tray(item) or item == Item.BURNT_TRAY:
		_pizza(item)
		_stack_plates(item,count)
		return
	if item == Item.EMPTY or count == 0:
		return
	if item in portion_bins:
		var bin := portion_bins[item]
		if bin.get_child_count():
			bin.get_child(0).reparent(self, false)
		else:
			var portion := new()
			add_child(portion)
			portion.models = models
			portion.portion_scenes = portion_scenes
			portion.show_item(item)
		return
	if models.get(item) != null:
		add_child(models[item].instantiate())
	elif item == Item.NORI:
		for i in 3:
			_place(food_scene(item), 3.85, Vector3(0, i * 0.022, i * 0.035), (i - 1) * 0.13)
	elif item in State.CONTENTS or item in State.MIX.values():
		var base: int = State.MIX.find_key(item) if item in State.MIX.values() else item
		var mask: int = State.CONTENTS[base]
		_place(food_scene(Item.BOWL), 2.7, Vector3.ZERO)
		var index := 0
		for ingredient in State.INPUTS:
			if ingredient != Item.CUT_DOUGH and mask & State.INPUTS[ingredient]:
				_place(food_scene(ingredient), 1.5, Vector3(0.11, 0.14, 0).rotated(Vector3.UP, index * 2.1))
				index += 1
	elif item in State.SKILLETS:
		_place(SKILLET, 1.88, Vector3.ZERO, 0.73)
		if item != Item.SKILLET:
			var food := item
			if item in State.FRYING:
				food = State.PAN_FOOD.find_key(item)
			elif item == Item.PAN_BURNT:
				food = Item.BURNT
			_place(food_scene(food), 3.25, Vector3.UP * 0.06)
	elif item == Item.NORI_RICE:
		_place(food_scene(Item.NORI), 3.25, Vector3.ZERO)
		_place(food_scene(Item.POT_READY), 2.9, Vector3.UP * 0.05)
	elif item in State.POTS:
		_show_pot(item, was_boiling)
	elif item == Item.DIRTY_PLATES:
		_place(DIRTY, 2.55, Vector3.ZERO)
	elif (item in State.PLATE_ITEMS and item in FOOD_PATHS) or item in State.COOKED.values():
		var serving := _place(food_scene(item), 2.55, Vector3.ZERO)
		if item >= Item.BUN:
			var reusable_content := serving.find_child("ReusableFoodContent", true, false) as Node3D
			if reusable_content != null:
				# Scale the complete native food assembly as one piece, just as
				# the previous baked content mesh; retain original relative poses.
				var box := global_transform.affine_inverse() * reusable_content.global_transform * model_bounds(reusable_content)
				var ratio := 0.57 / maxf(box.size.x, box.size.z)
				reusable_content.scale *= Vector3(ratio, 1, ratio)
			else:
				for mesh in serving.find_children("*_content", "MeshInstance3D", true, false):
					var box: AABB = global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
					var ratio := 0.57 / maxf(box.size.x, box.size.z)
					mesh.scale *= Vector3(ratio, 1, ratio)
			if item in State.COOKED.values():
				var dish := serving.find_child("Porcelain", true, false)
				if dish:
					dish.hide()
	elif item in State.PLATE_ITEMS:
		_place(PLATE, 2.55, Vector3.ZERO)
		if item >= Item.CUCUMBER_PLATE:
			_show_partial_plate(item)
		elif item == Item.PLATED_DUO:
			_place(food_scene(Item.ROAST_PEPPER), 2.04, Vector3(-0.121, 0.052, 0))
			_place(food_scene(Item.ROAST_MUSHROOM), 1.95, Vector3(0.148, 0.052, 0))
		elif item != Item.PLATE:
			_place(food_scene(Item.ROAST_PEPPER if item == Item.PLATED_PEPPER else Item.ROAST_MUSHROOM),
					4.15 if item == Item.PLATED_PEPPER else 3.25, Vector3.UP * 0.052)
	else:
		var scene := portion_scenes[item] if portion_scenes.has(item) else food_scene(item)
		var portion := _place(scene, PORTION_SCALE.get(item, 3.25), Vector3.ZERO)
		if item == Item.PASTA:
			portion.scale.z *= 1.65
		elif item == Item.WRAP:
			portion.scale.y *= 0.25
	_stack_plates(item,count)


func _stack_plates(item: State.Item, count: int) -> void:
	# Raise the whole top serving, including toppings, above the nested stack.
	if count > 1:
		const STEP := 0.074
		for part in get_children():
			part.position.y += (count - 1) * STEP
		for index in count - 1:
			_place(DIRTY if item == Item.DIRTY_PLATES else PLATE, 2.55, Vector3.UP * (index * STEP))


func _show_partial_plate(item: State.Item) -> void:
	var parts: Array[int] = []
	for id in State.PLATE_PARTS:
		if id != Item.NORI_RICE and State.PLATE_MASK[item] & State.PLATE_PARTS[id]:
			parts.append(id)
	# Spread toppings sideways so the first ingredient remains visible.
	for id in parts:
		var side := 0.0 if parts.size() == 1 else (-1.0 if id == parts[0] else 1.0)
		var model := _place(food_scene(id), 3.25, Vector3(side * 0.136, 0.064, 0))
		if side != 0:
			model.scale *= Vector3(0.58, 0.8, 0.85)
		if id == Item.WRAP:
			model.scale.y *= 0.25


func _show_pot(item: State.Item, was_boiling: bool) -> void:
	# The GLB hinge is on +Z. Open sideways in hand to clear the chef.
	var pot := _place(food_scene(Item.POT), 1.65, Vector3.ZERO, PI / 2 if carried else PI)
	var lid := pot.find_child("K_POT_lid", true, false) as Node3D
	if item in State.BOILING:
		return
	if item == Item.POT:
		lid.hide()
		return
	if was_boiling:
		lid.create_tween().tween_property(lid, "rotation:x", 1.85, 0.22).set_trans(Tween.TRANS_SINE)
	else:
		lid.rotation.x = 1.85
	var filling_position := Vector3.UP * (0.207 * pot.scale.y)
	if item == Item.PASTA_READY:
		_place(food_scene(item), 3.35, filling_position)
	elif item in State.BURNT:
		_place(food_scene(Item.BURNT), 3.9, filling_position)
	else:
		_place(food_scene(item), 4.1, filling_position)


func _place(scene: PackedScene, factor: float, at: Vector3, yaw := 0.0) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	add_child(model)
	if model.has_method("set_carried"):
		model.call("set_carried",carried)
	return model


# Normalize by the visible mesh, including nested GLB transforms and pivots.
func show_stock(item: State.Item) -> void:
	if _displayed == item:
		return
	_displayed = item
	if item in [Item.BUN, Item.CHEESE]:
		_place(food_scene(item), 4.65, Vector3.UP * 0.02, -0.18)
		return
	if item == Item.RICE:
		# A single heaped bowl matches the turquoise rice icon.
		var bowl := _place(preload("res://assets/equipment/containers/K_BOWL.glb"), 4.25, Vector3.UP * 0.022)
		bowl.scale.y = 2.7
		var glaze := StandardMaterial3D.new()
		glaze.albedo_color = Color("447c7d")
		glaze.roughness = 0.32
		for part in bowl.find_children("*", "MeshInstance3D", true, false):
			part.material_override = glaze
		var rim := TorusMesh.new()
		rim.inner_radius = 0.418
		rim.outer_radius = 0.47
		rim.rings = 32
		rim.ring_segments = 8
		var lip := MeshInstance3D.new()
		lip.mesh = rim
		var ceramic := StandardMaterial3D.new()
		ceramic.albedo_color = Color("e6d7ba")
		lip.material_override = ceramic
		lip.position.y = 0.263
		add_child(lip)
		_place(food_scene(item), 5.58, Vector3.UP * 0.212)
		return
	if item == Item.NORI:
		# Stagger the glossy sheets so the three dark edges stay distinct.
		for i in 3:
			var sheet := _place(food_scene(item), 4.05, Vector3(0.077 * (i - 1), 0.086 + i * 0.044, (1 - i) * 0.086), (i - 1) * 0.19)
			sheet.rotation.x = 0.155
		return
	# A single curled prawn fills the ice bed. Two opposing cuts fill a butcher tray.
	if item == Item.CRAB:
		_place(food_scene(item), 3.75, Vector3.UP * 0.035)
		return
	if item == Item.SHRIMP:
		_place(food_scene(item), 4.95, Vector3.UP * 0.035)
		return
	if item in [Item.CHICKEN, Item.BEEF]:
		for side in [-1, 1]:
			var cut := _place(food_scene(item), 4.02, Vector3(0, 0.04, side * 0.213), PI if side > 0 else 0.0)
			cut.scale.z *= 0.82
		return
	if item == Item.WRAP:
		for i in 3:
			var flatbread := _place(food_scene(item), 5.52, Vector3.UP * (0.02 + i * 0.084), i * 0.16)
			flatbread.scale.y *= 0.18
		return
	if item == Item.CUCUMBER:
		# Opposite stems, with enough space to read each silhouette.
		for side in [-1, 1]:
			var cucumber := _place(food_scene(item), 4.3, Vector3(0, 0.03, side * 0.173), PI if side < 0 else 0.0)
			cucumber.rotation.y += 0.13
		return
	_fill_stock(food_scene(item), item)


func _fill_stock(scene: PackedScene, item := Item.EMPTY) -> void:
	var long_food := item in [Item.FISH, Item.PASTA]
	var columns := 3 if item in [Item.POTATO, Item.TOMATO] else 2
	var rows := 3 if long_food else 2
	if long_food:
		columns = 1
	var sample: Node3D = scene.instantiate()
	add_child(sample)
	var bounds := model_bounds(sample)
	var yaw := PI / 2 if long_food and bounds.size.z > bounds.size.x else 0.0
	var oriented := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * bounds
	var depth := 1.0 / rows
	var factor := minf(0.96 / columns / maxf(oriented.size.x, 0.01), depth / maxf(oriented.size.z, 0.01))
	factor = minf(factor, 0.42 / maxf(oriented.size.y, 0.01))
	for i in rows * columns:
		var model: Node3D = sample if i == 0 else scene.instantiate()
		if i > 0:
			add_child(model)
		var x := (float(i % columns) + 0.5) / columns - 0.5
		var z := (floorf(float(i) / columns) + 0.5) / rows - 0.5
		model.rotation.y = yaw + (i - 1) * 0.075
		model.scale = Vector3.ONE * factor
		model.position = Vector3(x, 0.02 + oriented.size.y * factor * 0.5, z) - model.basis * bounds.get_center()


static func model_bounds(sample: Node3D) -> AABB:
	var bounds := AABB()
	var local := sample.global_transform.affine_inverse()
	for mesh in sample.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = local * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	return bounds
