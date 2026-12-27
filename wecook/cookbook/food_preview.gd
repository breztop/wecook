extends SubViewportContainer
## A single independent 3D viewport. It loads only the selected food's
## original packed scene; no KitchenItemView scopes or gameplay nodes.
var _catalog
var _rotor: Node3D
var _shown: Array = []
@onready var viewport: SubViewport = $Viewport
@onready var display: Node3D = $Viewport/Stage/Display

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	$Viewport/Stage/Camera.look_at_from_position(Vector3(0,3.35,4.65),Vector3(0,.55,0))
	$Viewport/Stage/Camera.make_current()

func set_active(active:bool) -> void:
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	set_process(active)

func show_items(catalog, items: Array) -> void:
	_catalog = catalog
	if _shown == items:
		return
	_shown = items.duplicate()
	for child in display.get_children():
		display.remove_child(child)
		child.queue_free()
	_rotor = Node3D.new()
	display.add_child(_rotor)
	var renderable: Array[int] = []
	for item in items:
		if not catalog.path_for(item).is_empty():
			renderable.append(item)
	if renderable.is_empty():
		return
	var count := mini(renderable.size(),3)
	for n in count:
		var model := _instantiate(renderable[n], 2.65 if count == 1 else 1.08)
		if model != null:
			model.position.x = (n - (count - 1) * .5) * 1.25
	_rotor.rotation.y = -.28

func _instantiate(item: int, span: float) -> Node3D:
	var path: String = _catalog.path_for(item)
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var holder := Node3D.new()
	_rotor.add_child(holder)
	var instance := packed.instantiate() as Node3D
	if instance == null:
		holder.queue_free()
		return null
	holder.add_child(instance)
	var bounds := AABB()
	var inverse := holder.global_transform.affine_inverse()
	var meshes := holder.find_children("*","MeshInstance3D",true,false)
	if instance is MeshInstance3D:
		meshes.append(instance)
	for mesh in meshes:
		var box: AABB = inverse * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	var extent := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if extent > .0001:
		var scale_factor := span / extent
		instance.position -= bounds.get_center()
		holder.scale = Vector3.ONE * scale_factor
		holder.position.y = bounds.size.y * .5 * scale_factor + .05
	return holder

func _process(delta: float) -> void:
	if is_instance_valid(_rotor) and is_visible_in_tree():
		_rotor.rotation.y += delta * .34
