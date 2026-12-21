extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const PLATE := preload("res://assets/equipment/containers/K_PLATE.glb")
const DIRTY := preload("res://assets/equipment/containers/K_PLATE_DIRTY.glb")
const FOOD := {
	Item.TOMATO: preload("res://assets/ingredients/bulb/F_BULB_TOMATO_RAW.glb"),
	Item.LETTUCE: preload("res://assets/ingredients/leaf/F_LEAF_LETTUCE_RAW.glb"),
	Item.POTATO: preload("res://assets/ingredients/bulb/F_BULB_POTATO_RAW.glb"),
	Item.CHICKEN: preload("res://assets/ingredients/chunk/F_CHUNK_CHICKEN_RAW.glb"),
	Item.BEEF: preload("res://assets/ingredients/chunk/F_CHUNK_BEEF_RAW.glb"),
	Item.PASTA: preload("res://assets/ingredients/dough/F_DOUGH_PASTA_RAW.glb"),
	Item.WRAP: preload("res://assets/ingredients/sheet/F_SHEET_FAJITA_RAW.glb"),
	Item.CUT_TOMATO: preload("res://assets/ingredients/bulb/F_BULB_TOMATO_CUT.glb"),
	Item.CUT_LETTUCE: preload("res://assets/ingredients/leaf/F_LEAF_LETTUCE_CUT.glb"),
	Item.CUT_POTATO: preload("res://assets/ingredients/bulb/F_BULB_POTATO_CUT.glb"),
	Item.CUT_CHICKEN: preload("res://assets/ingredients/chunk/F_CHUNK_CHICKEN_CUT.glb"),
	Item.CUT_BEEF: preload("res://assets/ingredients/chunk/F_CHUNK_BEEF_CUT.glb"),
	Item.PASTA_RAW: preload("res://assets/ingredients/dough/F_DOUGH_PASTA_RAW.glb"),
	Item.PASTA_READY: preload("res://assets/ingredients/dough/F_DOUGH_PASTA_COOK.glb"),
	Item.HOT_TOMATO: preload("res://assets/ingredients/bulb/F_BULB_TOMATO_COOK.glb"),
	Item.HOT_BEEF: preload("res://assets/ingredients/chunk/F_CHUNK_BEEF_COOK.glb"),
	Item.HOT_FISH: preload("res://assets/ingredients/sweep/F_SWEEP_FISH_COOK.glb"),
	Item.HOT_SHRIMP: preload("res://assets/ingredients/sweep/F_SWEEP_SHRIMP_COOK.glb"),
	Item.HOT_MUSHROOM: preload("res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_COOK.glb"),
	Item.HOT_CHICKEN: preload("res://assets/ingredients/chunk/F_CHUNK_CHICKEN_COOK.glb"),
	Item.HOT_POTATO: preload("res://assets/ingredients/bulb/F_BULB_POTATO_COOK.glb"),
	Item.TOMATO_PASTA_DISH: preload("res://assets/dishes/pasta/D_PASTA_TOMATO_PASTA.glb"),
	Item.SALAD_DISH: preload("res://assets/dishes/salad/D_SALAD_LETTUCE_SALAD.glb"),
	Item.TOMATO_SALAD_DISH: preload("res://assets/dishes/salad/D_SALAD_LETTUCE_TOMATO_SALAD.glb"),
	Item.GARDEN_SALAD_DISH: preload("res://assets/dishes/salad/D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD.glb"),
	Item.FRIES_DISH: preload("res://assets/dishes/fried/D_FRIED_FRIES.glb"),
	Item.NUGGETS_DISH: preload("res://assets/dishes/fried/D_FRIED_NUGGETS.glb"),
	Item.COMBO_DISH: preload("res://assets/dishes/fried/D_FRIED_NUGGETS_FRIES.glb"),
	Item.BEEF_PASTA_DISH: preload("res://assets/dishes/pasta/D_PASTA_BEEF_PASTA.glb"),
	Item.SEAFOOD_PASTA_DISH: preload("res://assets/dishes/pasta/D_PASTA_SEAFOOD_PASTA.glb"),
	Item.MUSHROOM_PASTA_DISH: preload("res://assets/dishes/pasta/D_PASTA_MUSHROOM_PASTA.glb"),
	Item.BEEF_WRAP_DISH: preload("res://assets/dishes/burrito/D_BURRITO_BEEF_BURRITO.glb"),
	Item.MUSHROOM_WRAP_DISH: preload("res://assets/dishes/burrito/D_BURRITO_MUSHROOM_BURRITO.glb"),

	Item.FISH: preload("res://assets/ingredients/sweep/F_SWEEP_FISH_RAW.glb"),
	Item.CUT_FISH: preload("res://assets/ingredients/sweep/F_SWEEP_FISH_CUT.glb"),
	Item.SHRIMP: preload("res://assets/ingredients/sweep/F_SWEEP_SHRIMP_RAW.glb"),
	Item.CUT_SHRIMP: preload("res://assets/ingredients/sweep/F_SWEEP_SHRIMP_CUT.glb"),
	Item.CUCUMBER: preload("res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_RAW.glb"),
	Item.CUT_CUCUMBER: preload("res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_CUT.glb"),
	Item.RICE: preload("res://assets/ingredients/grain/F_GRAIN_RICE_RAW.glb"),
	Item.NORI: preload("res://assets/ingredients/sheet/F_SHEET_NORI_SEAWEED_RAW.glb"),
	Item.POT: preload("res://assets/equipment/utensils/K_POT.glb"),
	Item.POT_RAW: preload("res://assets/ingredients/grain/F_GRAIN_RICE_RAW.glb"),
	Item.POT_READY: preload("res://assets/ingredients/grain/F_GRAIN_RICE_COOK.glb"),
	Item.PASTA_BURNT: preload("res://assets/ingredients/dough/F_DOUGH_PASTA_BURN.glb"),
	Item.POT_BURNT: preload("res://assets/ingredients/grain/F_GRAIN_RICE_BURN.glb"),
	Item.FISH_PLATE: preload("res://assets/dishes/sushi/D_SUSHI_FISH_SASHIMI.glb"),
	Item.SHRIMP_PLATE: preload("res://assets/dishes/sushi/D_SUSHI_SHRIMP_SASHIMI.glb"),
	Item.FISH_ROLL: preload("res://assets/dishes/sushi/D_SUSHI_FISH_SUSHI.glb"),
	Item.CUCUMBER_ROLL: preload("res://assets/dishes/sushi/D_SUSHI_CUCUMBER_SUSHI.glb"),
	Item.PEPPER: preload("res://assets/original/WC_PEPPER_RAW.glb"),
	Item.CUT_PEPPER: preload("res://assets/original/WC_PEPPER_CUT.glb"),
	Item.ROAST_PEPPER: preload("res://assets/original/WC_PEPPER_COOK.glb"),
	Item.BURNT: preload("res://assets/original/WC_PEPPER_BURN.glb"),
	Item.MUSHROOM: preload("res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_RAW.glb"),
	Item.CUT_MUSHROOM: preload("res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_CUT.glb"),
	Item.ROAST_MUSHROOM: preload("res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_COOK.glb"),
}
var models: Dictionary[State.Item, PackedScene] = {}
var _displayed := Item.EMPTY
var _count := 0


func show_item(item: State.Item, count := 1, dirty := false) -> void:
	if item == _displayed and _count == count:
		return
	_displayed = item
	_count = count
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item == Item.EMPTY or count == 0:
		return
	if models.get(item) != null:
		add_child(models[item].instantiate())
	elif item == Item.NORI_RICE:
		_place(FOOD[Item.NORI], 3.25, Vector3.ZERO)
		_place(FOOD[Item.POT_READY], 2.9, Vector3.UP * 0.05)
	elif item in State.POTS:
		_place(FOOD[Item.POT],1.53,Vector3.ZERO)
		if item != Item.POT:
			_place(FOOD[item],3.24,Vector3.UP*0.32)
	elif item in [Item.FISH_PLATE,Item.SHRIMP_PLATE,Item.FISH_ROLL,Item.CUCUMBER_ROLL, Item.TOMATO_PASTA_DISH, Item.SALAD_DISH, Item.TOMATO_SALAD_DISH, Item.GARDEN_SALAD_DISH, Item.FRIES_DISH, Item.NUGGETS_DISH, Item.COMBO_DISH, Item.BEEF_PASTA_DISH, Item.SEAFOOD_PASTA_DISH, Item.MUSHROOM_PASTA_DISH, Item.BEEF_WRAP_DISH, Item.MUSHROOM_WRAP_DISH]:
		_place(FOOD[item],2.55,Vector3.ZERO)
	elif item in State.PLATE_ITEMS:
		for index in mini(count, 5):
			_place(DIRTY if dirty else PLATE, 2.18, Vector3.UP * (index * 0.048))
		if item >= Item.CUCUMBER_PLATE:
			var h := 0.068
			for id in State.PLATE_PARTS:
				if id != Item.NORI_RICE and State.PLATE_MASK[item] & State.PLATE_PARTS[id]:
					_place(FOOD[id],3.25,Vector3.UP*h)
					h+=0.085
		elif item == Item.PLATED_DUO:
			_place(FOOD[Item.ROAST_PEPPER], 2.04, Vector3(-0.121, 0.052, 0))
			_place(FOOD[Item.ROAST_MUSHROOM], 2.95, Vector3(0.124, 0.052, 0))
		elif item != Item.PLATE:
			_place(FOOD[Item.ROAST_PEPPER if item == Item.PLATED_PEPPER else Item.ROAST_MUSHROOM],
					2.88 if item == Item.PLATED_PEPPER else 4.42, Vector3.UP * 0.052)
	else:
		var factor := 4.7 if item in [Item.MUSHROOM, Item.CUT_MUSHROOM, Item.ROAST_MUSHROOM] else 3.25
		if item == Item.SHRIMP:
			factor = 4.35
		_place(FOOD[item], factor, Vector3.ZERO)


func _place(scene: PackedScene, factor: float, at: Vector3, yaw := 0.0) -> void:
	var model := scene.instantiate() as Node3D
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	add_child(model)


# Normalize by the visible mesh, including nested GLB transforms and pivots.
func show_stock(item: State.Item) -> void:
	if _displayed == item:
		return
	_displayed = item
	var layers := item in [Item.NORI, Item.WRAP]
	var long_food := item in [Item.FISH, Item.CUCUMBER, Item.PASTA]
	var columns := 1 if layers else (3 if item in [Item.POTATO, Item.SHRIMP, Item.TOMATO] else 2)
	var rows := 3 if long_food or layers else 2
	if long_food:
		columns = 1
	var sample: Node3D = FOOD[item].instantiate()
	add_child(sample)
	var bounds := AABB()
	for mesh in sample.find_children("*", "MeshInstance3D", true, false):
		var local: AABB = global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(local) if bounds.has_volume() else local
	var yaw := PI / 2 if long_food and bounds.size.z > bounds.size.x else 0.0
	var oriented := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * bounds
	var depth := 1.0 if layers else 1.0 / rows
	var factor := minf(0.96 / columns / maxf(oriented.size.x, 0.01), depth / maxf(oriented.size.z, 0.01))
	factor = minf(factor, 0.42 / maxf(oriented.size.y, 0.01))
	for i in rows * columns:
		var model: Node3D = sample if i == 0 else FOOD[item].instantiate()
		if i > 0:
			add_child(model)
		var x := (float(i % columns) + 0.5) / columns - 0.5
		var z := 0.0 if layers else (floorf(float(i) / columns) + 0.5) / rows - 0.5
		var y := 0.02 + (i * 0.056 if layers else 0.0)
		model.rotation.y = yaw + (i - 1) * 0.075
		model.scale = Vector3.ONE * factor
		model.position = Vector3(x, y + oriented.size.y * factor * 0.5, z) - model.basis * bounds.get_center()
