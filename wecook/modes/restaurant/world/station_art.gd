extends RefCounted
## Borrow only the cooperation fixtures' Visual subtree and exact item anchor.
## Never mount their StaticBody, station script, selection or interaction rules.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const Trim := preload("res://kitchen/world/station_trim.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const COMPONENTS := "res://kitchen/components/"
const SHARED := {
	"board": "board", "counter": "counter", "rack": "plates",
	"stove": "range", "fryer": "fryer", "sink": "sink",
	"trash": "bin", "return": "returns", "pass": "pass", "grill": "pan"
}
const TABLETOP := ["mixer", "belt", "left", "right", "drop", "split"]
# Owned by one restaurant. Shared GLB/material resources are not copied.
var _templates: Dictionary = {}


static func shared_kind(kind: String, model: String) -> String:
	return "crate" if model == "CRATE" else SHARED.get(kind, "")


func mount(root: Node3D, name: String, rotation_y: float, scale_y := 1.0) -> float:
	if not _templates.has(name):
		var scene := load(COMPONENTS + name + ".tscn") as PackedScene
		var fixture := scene.instantiate()
		var visual := fixture.get_node_or_null("Visual") as Node3D
		var anchor := fixture.get_node_or_null("ItemAnchor") as Node3D
		if visual == null or anchor == null:
			fixture.free()
			return -1.0
		var height := anchor.position.y
		fixture.remove_child(visual)
		fixture.free()
		# Keep imported nested scenes instanced. Reassign only the visual
		# nodes that were owned by the temporary outer station.
		for node in visual.find_children("*", "", true, false):
			if node.owner == null:
				node.owner = visual
		var packed := PackedScene.new()
		if packed.pack(visual) != OK:
			visual.free()
			return -1.0
		visual.free()
		_templates[name] = {"scene":packed, "height":height}
	var template: Dictionary = _templates[name]
	var instance: Node3D = template.scene.instantiate()
	instance.name = "CoopVisual"
	instance.rotation.y += rotation_y
	instance.scale.y *= scale_y
	root.add_child(instance)
	if name == "crate":
		Trim.open_crate(instance)
	elif name in ["plates", "returns", "range", "pan", "fryer"]:
		var garnish := Trim.new()
		instance.add_child(garnish)
		garnish.name = "CoopTrim"
		match name:
			"plates":
				garnish.clean_tray()
			"returns":
				garnish.returns_tray()
			_:
				var kind: State.Kind = {"range":State.Kind.RANGE, "pan":State.Kind.PAN, "fryer":State.Kind.FRYER}[name]
				garnish.dress(kind)
				garnish.scale = Vector3(.72,.92,.99)
	return template.height * scale_y


# The remaining tabletop appliances are existing restaurant meshes. Put
# them on a low version of the same cabinet, not on the floor.
func tabletop_base(root: Node3D, kind: String, rotation_y: float) -> float:
	if kind not in TABLETOP:
		return 0.0
	mount(root, "counter", rotation_y, .64)
	return .55

# The same cooperative crate trim and stock population, including the original
# icon and category colour. Restaurant-only supplies also use the common layout.
func stock(root: Node3D, view, key: String, yaw: float) -> void:
	var trim := Trim.new()
	root.add_child(trim)
	trim.name = "CoopStockTrim"
	trim.rotation.y = yaw
	view.rotation.y = yaw
	var food_id: int = view.shared_food(key)
	if food_id != Item.EMPTY:
		trim.market(food_id)
		view.show_stock(food_id)
	else:
		var scene: PackedScene = load(view.Paths.MODELS[view.Menu.ITEMS[key][1]])
		trim.market(Item.EMPTY, scene)
		view._fill_stock(scene)
