extends Node3D
## Keep the real shared kitchen serving on every waiting guest. The short
## timer is a separate badge; the complete recipe is in the targeted HUD.
const View = preload("res://kitchen/world/kitchen_item_view.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
static var _cube: BoxMesh
static var _background: StandardMaterial3D
static var _normal: StandardMaterial3D
static var _urgent: StandardMaterial3D
var fill = MeshInstance3D.new()
var food: Node3D
var dish_key: String

static func _mat(tint: String, unshaded := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func _resources() -> void:
	if _cube != null: return
	_cube = BoxMesh.new()
	_background = _mat("213237",true)
	_normal = _mat("7cecb0",true)
	_urgent = _mat("ff8453",true)

func _init(dish: String):
	_resources()
	position.y = 1.93
	dish_key = dish
	food = View.new()
	add_child(food)
	food.scale = Vector3.ONE * .9
	var base = MeshInstance3D.new()
	base.mesh = _cube
	base.scale = Vector3(.94, .064, .16)
	base.position = Vector3(0, -.045, .5)
	base.material_override = _background
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	fill.mesh = _cube
	fill.material_override = _normal
	fill.scale = Vector3(.88,.07,.115)
	fill.position = Vector3(0, 0, .5)
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fill)

func _ready() -> void:
	food.show_item(Menu.item_id(dish_key))
	for part in food.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func show_order(waiting: bool, fraction: float):
	visible = waiting
	if not waiting:
		return
	var ratio := clampf(fraction, .01, 1)
	fill.scale.x = .88 * ratio
	fill.position.x = -.44 * (1 - ratio)
	var material := _normal if fraction > .4 else _urgent
	if fill.material_override != material:
		fill.material_override = material
