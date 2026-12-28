extends Node3D
# A compact floating order card, with a real 3D serving above the seat.
const View = preload("kitchen_item_view.gd")
var fill = MeshInstance3D.new()
var food: Node3D
var dish_key: String
var surface = StandardMaterial3D.new()


func _init(dish: String):
	position.y = 1.93
	dish_key = dish
	food = View.new()
	add_child(food)
	food.scale = Vector3.ONE * .9
	var base = MeshInstance3D.new()
	base.mesh = BoxMesh.new()
	base.mesh.size = Vector3(.94, .064, .16)
	base.position = Vector3(0, -.045, .5)
	var bg = StandardMaterial3D.new()
	bg.albedo_color = Color("213237")
	base.material_override = bg
	add_child(base)
	fill.mesh = BoxMesh.new()
	fill.mesh.size = Vector3(.88, .07, .115)
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.material_override = surface
	fill.position = Vector3(0, 0, .5)
	add_child(fill)


func _ready() -> void:
	food.display(dish_key)
	for part in food.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_order(waiting: bool, fraction: float):
	visible = waiting
	if not waiting:
		return
	fill.scale.x = clampf(fraction, .01, 1)
	fill.position.x = -.44 * (1 - fill.scale.x)
	surface.albedo_color = Color("7cecb0") if fraction > .4 else Color("ff8453")
