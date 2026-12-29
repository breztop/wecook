extends "res://kitchen/world/kitchen_item_view.gd"
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Paths = preload("visuals.gd")
var item = ""
var stock_count := -1
static func shared_food(key: String) -> int:
	return Menu.item_id(key)


func display_plates(count: int, top := "") -> void:
	var key := "rack:" + top
	if item == key and stock_count == count:
		return
	item = key
	stock_count = count
	# Public ItemView draws the loaded serving above the stack when needed.
	show_item(Item.PLATE if top.is_empty() else Menu.item_id(top), mini(count + int(not top.is_empty()), 6))



static func model(
	id: String, parent: Node3D, at := Vector3.ZERO, factor := 2.0, yaw := 0.0
) -> Node3D:
	var obj = load(Paths.MODELS[id]).instantiate()
	parent.add_child(obj)
	obj.position = at
	obj.scale = Vector3.ONE * factor * Paths.SCALE.get(id, 1.0)
	obj.rotation_degrees.y = yaw - 90
	return obj


func display(key: String, units := 1):
	var count := clampi(units,1,6) if key == "dirty" else 1
	if item == key and stock_count == count:
		return
	item = key
	stock_count = count
	show_item(Menu.item_id(key),count)
