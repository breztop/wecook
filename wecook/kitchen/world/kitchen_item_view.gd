extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const PLATE := preload("res://assets/equipment/containers/K_PLATE.glb")
const DIRTY := preload("res://assets/equipment/containers/K_PLATE_DIRTY.glb")
const FOOD := {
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
	elif item in State.PLATE_ITEMS:
		for index in mini(count, 5):
			_place(DIRTY if dirty else PLATE, 2.18, Vector3.UP * (index * 0.048))
		if item == Item.PLATED_DUO:
			_place(FOOD[Item.ROAST_PEPPER], 2.04, Vector3(-0.121, 0.052, 0))
			_place(FOOD[Item.ROAST_MUSHROOM], 2.95, Vector3(0.124, 0.052, 0))
		elif item != Item.PLATE:
			_place(FOOD[Item.ROAST_PEPPER if item == Item.PLATED_PEPPER else Item.ROAST_MUSHROOM],
					2.88 if item == Item.PLATED_PEPPER else 4.42, Vector3.UP * 0.052)
	else:
		var factor := 4.7 if item in [Item.MUSHROOM, Item.CUT_MUSHROOM, Item.ROAST_MUSHROOM] else 3.25
		if count == 1:
			_place(FOOD[item], factor, Vector3.ZERO)
		else:
			for i in count:
				var offset := Vector3((i % 3 - 1) * 0.37, 0, (floori(i / 3.0) - 0.5) * 0.34)
				_place(FOOD[item], factor * 0.85, offset, i * 1.1)


func _place(scene: PackedScene, factor: float, at: Vector3, yaw := 0.0) -> void:
	var model := scene.instantiate() as Node3D
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	add_child(model)
