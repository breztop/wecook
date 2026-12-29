extends "res://kitchen/world/kitchen_item_view.gd"
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Paths = preload("visuals.gd")
var item = ""
var stock_count := -1
static func shared_food(key: String) -> int:
	return Menu.item_id(key)


func display_plates(count: int) -> void:
	if item == "plates" and stock_count == count:
		return
	item = "plates"
	stock_count = count
	show_item(Item.PLATE, mini(count, 6))



static func model(
	id: String, parent: Node3D, at := Vector3.ZERO, factor := 2.0, yaw := 0.0
) -> Node3D:
	var obj = load(Paths.MODELS[id]).instantiate()
	parent.add_child(obj)
	obj.position = at
	obj.scale = Vector3.ONE * factor * Paths.SCALE.get(id, 1.0)
	obj.rotation_degrees.y = yaw - 90
	return obj


func display(key: String):
	if item == key:
		return
	item = key
	stock_count = -1
	show_item(Menu.item_id(key))
