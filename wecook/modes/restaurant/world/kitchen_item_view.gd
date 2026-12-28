extends "res://kitchen/world/kitchen_item_view.gd"
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Paths = preload("visuals.gd")
var item = ""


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
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item == "":
		return
	if item in Menu.parts and item not in ["stack", "melt"]:
		var y = 0.0
		for part in Menu.parts[item]:
			model(Menu.ITEMS[part][1], self, Vector3.UP * y, 2.8)
			y += .09
		return
	var factor = (
		2.1
		if item in ["plate", "dirty", "plates", "juice", "sweet", "starter"] or item in Menu.PRICES
		else 4.0
	)
	var id = "PLATE_STACK" if item == "plates" else Menu.ITEMS[item][1]
	model(id, self, Vector3.ZERO, factor * (0.9 if carried else 1.0))
