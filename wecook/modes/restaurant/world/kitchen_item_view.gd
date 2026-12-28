extends "res://kitchen/world/kitchen_item_view.gd"
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Paths = preload("visuals.gd")
var item = ""
var stock_count := -1
const SAME_FOOD := {
	"raw": Item.BEEF, "bun": Item.BUN, "cheese": Item.CHEESE,
	"lettuce": Item.LETTUCE, "redfruit": Item.TOMATO, "greenfruit": Item.CUCUMBER,
	"root": Item.CARROT, "potato": Item.POTATO, "dough": Item.DOUGH,
	"hen": Item.CHICKEN, "cap": Item.MUSHROOM, "catch": Item.FISH,
	"shrimp": Item.SHRIMP, "shell": Item.EGG, "link": Item.SAUSAGE,
	"noodles": Item.PASTA,
	"leaf": Item.CUT_LETTUCE, "tomato": Item.CUT_TOMATO,
	"cucumber": Item.CUT_CUCUMBER, "carrot": Item.CUT_CARROT,
	"mushroom": Item.CUT_MUSHROOM,
	"plate": Item.PLATE, "dirty": Item.DIRTY_PLATES,
	"burger": Item.BURGER_DISH, "deluxe": Item.CHEESEBURGER_DISH,
	"green": Item.GREEN_BURGER_DISH, "simple": Item.SALAD_DISH,
	"red": Item.TOMATO_SALAD_DISH, "crisp": Item.GARDEN_SALAD_DISH,
	"pomodoro": Item.TOMATO_PASTA_DISH, "ragu": Item.BEEF_PASTA_DISH,
	"fungi": Item.MUSHROOM_PASTA_DISH, "fish": Item.SEARED_FISH_DISH,
	"rare": Item.BEEF_DISH, "medium": Item.BEEF_DISH, "well": Item.BEEF_DISH,
}
static func shared_food(key: String) -> int:
	return SAME_FOOD.get(key, Item.EMPTY)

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
	# Reset the shared view cache only on a real item change.
	_displayed = Item.EMPTY
	_count = 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item == "":
		return
	var same := shared_food(item)
	if same != Item.EMPTY:
		show_item(same)
		return
	if item in Menu.parts and item not in ["stack", "melt"]:
		var y = 0.0
		for part in Menu.parts[item]:
			model(Menu.ITEMS[part][1], self, Vector3.UP * y, 2.8)
			y += .09
		return
	var factor = (
		2.1
		if item in ["juice", "sweet", "starter"] or item in Menu.PRICES
		else 4.0
	)
	var id = Menu.ITEMS[item][1]
	model(id, self, Vector3.ZERO, factor * (0.9 if carried else 1.0))
