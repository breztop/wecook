extends RefCounted
## Borrow only the cooperation fixtures' Visual subtree and exact item anchor.
## Never mount their StaticBody, station script, selection or interaction rules.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const Trim := preload("res://kitchen/world/station_trim.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const Station := preload("res://kitchen/world/kitchen_station.gd")
const FloorStation := preload("res://kitchen/components/seafood_floor_fixture.gd")
const COMPONENTS := "res://kitchen/components/"
const SHARED := {
	"board": "board", "counter": "counter", "rack": "plates",
	"mixer": "mixer", "oven": "oven", "griddle": "griddle",
	"stove": "range", "fryer": "fryer", "sink": "sink",
	"trash": "bin", "return": "returns", "pass": "pass", "grill": "pan",
	"tray": "pizza_tray", "steam": "seafood_floor_steam", "soup": "seafood_floor_soup",
	"seafood_grill": "seafood_floor_grill", "rinse": "seafood_floor_rinse",
	"bao_mix":"bao_mix","bao_proof":"bao_proof","bao_roll":"bao_roll","bao_form":"bao_form"
}
const TABLETOP := ["mixer", "belt", "left", "right", "drop", "split", "grab"]
# Owned by one restaurant. Shared GLB/material resources are not copied.
var _templates: Dictionary = {}
var _linens: Dictionary = {}
var _port_mesh: ArrayMesh
var _port_material: StandardMaterial3D
var _port_alternate_material: StandardMaterial3D
const TABLE_SETTING := preload("res://assets/restaurant/stage/components/table_setting.tscn")
const LINEN := preload("res://assets/restaurant/stage/table_linen.gdshader")


static func shared_kind(kind: String, model: String) -> String:
	if model == "CATCH": return "seafood_catch"
	return "crate" if model == "CRATE" else SHARED.get(kind, "")


func mount(root: Node3D, name: String, rotation_y: float, scale_y := 1.0) -> Vector3:
	if not _templates.has(name):
		var countertop_appliance := {"mixer":State.Kind.MIXER, "oven":State.Kind.OVEN, "griddle":State.Kind.GRIDDLE}
		var base := "counter" if name == "pizza_tray" or name in countertop_appliance else name
		var scene := load(COMPONENTS + base + ".tscn") as PackedScene
		var fixture := scene.instantiate()
		var visual := fixture.get_node_or_null("Visual") as Node3D
		var anchor := fixture.get_node_or_null("ItemAnchor") as Node3D
		if visual == null or anchor == null:
			fixture.free()
			return Vector3.INF
		var item_anchor := anchor.position
		var kind: int = countertop_appliance.get(name, fixture.kind)
		var floor_art: PackedScene = fixture.floor_fixture if fixture is FloorStation else null
		fixture.remove_child(visual)
		if floor_art:
			for child in visual.get_children(): child.free()
			var machine: Node3D = floor_art.instantiate()
			machine.name = "SharedFloorMachine"
			visual.add_child(machine)
			machine.owner = visual
		fixture.free()
		# Keep imported nested scenes instanced. Reassign only the visual
		# nodes that were owned by the temporary outer station.
		for node in visual.find_children("*", "", true, false):
			if node.owner == null:
				node.owner = visual
		var packed := PackedScene.new()
		if packed.pack(visual) != OK:
			visual.free()
			return Vector3.INF
		visual.free()
		_templates[name] = {"scene":packed, "anchor":item_anchor,"kind":kind,"floor":floor_art!=null}
	var template: Dictionary = _templates[name]
	var instance: Node3D = template.scene.instantiate()
	instance.name = "CoopVisual"
	instance.rotation.y += rotation_y
	instance.scale.y *= scale_y
	root.add_child(instance)
	var item_anchor: Vector3 = template.anchor
	var resolved := false
	if template.floor:
		var machine := instance.get_node("SharedFloorMachine")
		var anchor: Node3D = machine.find_child("FoodAnchor",true,false)
		if anchor == null: anchor = machine.find_child("DirtyInputAnchor",true,false)
		if anchor:
			item_anchor = root.to_local(anchor.global_position)
			resolved = true
	elif name == "pizza_tray":
		Station.mount_tray_visual(instance)
		item_anchor.y = .91
	elif template.kind in Station.APPLIANCES:
		var mounted := Station.mount_appliance_visual(instance,template.kind)
		item_anchor.y = mounted.height
		var anchor: Node3D = mounted.machine.get_node_or_null("FoodAnchor")
		if anchor:
			item_anchor = root.to_local(anchor.global_position)
			resolved = true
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
	# Imported appliance anchors already resolve to the rotated station's
	# coordinates. Generic ItemAnchor comes from the original station scene.
	if resolved:
		return item_anchor
	return Vector3(item_anchor.x,item_anchor.y*scale_y,item_anchor.z).rotated(Vector3.UP,rotation_y)


# The same cooperative crate trim and stock population, including the original
# icon and category colour. Restaurant-only supplies also use the common layout.
func stock(root: Node3D, view, key: String, yaw: float) -> void:
	var trim := Trim.new()
	root.add_child(trim)
	trim.name = "CoopStockTrim"
	trim.rotation.y = yaw
	view.rotation.y = yaw
	var food_id: int = preload("res://modes/restaurant/data/menu.gd").item_id(key)
	trim.market(food_id)
	view.show_stock(food_id)


# All functional furniture is bounded to its own existing 1.2 m grid cell.
# Use measured full transformed bounds, not one imported mesh's local AABB.
const TABLE := preload("res://assets/furniture/furnishings/FU_TABLE_ROUND.glb")
const CHAIR := preload("res://assets/furniture/furnishings/FU_CHAIR.glb")
const FURNITURE_TONES := ["b47748", "9b6e43", "7b746c", "a05f3e", "629780", "535d79", "b17b45", "b67572", "4c8f94", "b38b55"]

func _bounds(node: Node3D) -> AABB:
	var result := AABB()
	var found := false
	# Relative to node; includes nested GLTF transforms.
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var aabb: AABB = node.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		result = result.merge(aabb) if found else aabb
		found = true
	return result

func _fit(root: Node3D, model: PackedScene, extent: Vector3, at: Vector3, yaw: float) -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	var obj := model.instantiate() as Node3D
	holder.add_child(obj)
	var bounds := _bounds(obj)
	if bounds.size.x <= .001 or bounds.size.y <= .001 or bounds.size.z <= .001:
		return holder
	# Uniform horizontal rotation around an exactly centred footprint;
	# height separately calibrated against the shared avatar.
	obj.scale = extent / bounds.size
	obj.position = -Vector3(bounds.get_center().x * obj.scale.x, bounds.position.y * obj.scale.y, bounds.get_center().z * obj.scale.z)
	holder.position = at
	holder.rotation.y = yaw
	return holder

func _detail(root: Node3D, size: Vector3, at: Vector3, color: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .82
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	root.add_child(node)

func dining_table(root: Node3D, theme_index: int, yaw := 0.0) -> float:
	_fit(root, TABLE, Vector3(.98,.87,.98), Vector3.ZERO, 0)
	# A small cloth/placemat is flush with the tabletop; no extra occupied cell.
	var cloth := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = .43
	disc.bottom_radius = .43
	disc.height = .025
	disc.radial_segments = 24
	if not _linens.has(theme_index):
		var mat := ShaderMaterial.new()
		mat.shader = LINEN
		mat.set_shader_parameter("linen_tint",Color(FURNITURE_TONES[theme_index]))
		_linens[theme_index] = mat
	cloth.name = "Linen"
	cloth.mesh = disc
	cloth.material_override = _linens[theme_index]
	cloth.position.y = .88
	root.add_child(cloth)
	var place_setting := TABLE_SETTING.instantiate() as Node3D
	root.add_child(place_setting)
	place_setting.position.y = .893
	place_setting.rotation.y = yaw
	return .89

func dining_chair(root: Node3D, at: Vector3, yaw: float, theme_index: int) -> float:
	var chair := _fit(root, CHAIR, Vector3(.70,.91,.71), at, yaw)
	# Shared chair has its back at +Z; seat cushion faces the customer.
	_detail(chair, Vector3(.55,.045,.53), Vector3(0,.46,-.035), FURNITURE_TONES[theme_index])
	return .91

func partition(root: Node3D, kind: String, rot: int) -> float:
	# A continuous thin divider rather than floating chunky single-cell blocks.
	var trim := Node3D.new()
	root.add_child(trim)
	trim.rotation.y = rot * PI/2.0
	_detail(trim, Vector3(1.18,.13,.24), Vector3(0,.065,0), "7d6050")
	_detail(trim, Vector3(1.16,.48,.19), Vector3(0,.37,0), "d4c6a8")
	if kind == "window":
		for x in [-.53,.53]:
			_detail(trim, Vector3(.10,.66,.20), Vector3(x,.87,0), "936a48")
		_detail(trim,Vector3(1.16,.09,.23),Vector3(0,1.22,0),"936a48")
		_detail(trim,Vector3(1.20,.07,.38),Vector3(0,.67,0),"ac7848")
	else:
		_detail(trim,Vector3(1.18,.08,.23),Vector3(0,.65,0),"936a48")
	return .72

func appliance(root: Node3D, kind: String, id: String, yaw: float) -> float:
	var base := 0.0
	var size := Vector3(.97,.88,.97)
	if kind in TABLETOP:
		base = .62
		mount(root,"counter",yaw,.72)
		var support := root.get_node_or_null("CoopVisual") as Node3D
		if support != null:
			support.scale.x *= .96
			support.scale.z *= .96
		size = Vector3(.98,.31,.88)
		if kind == "mixer":
			size = Vector3(.78,.54,.67)
		elif kind == "grab":
			size = Vector3(.82,.58,.72)
	elif kind in ["washer","oven","cold","cleaner","portion","combine","grab"]:
		size = Vector3(1.05,1.08,.99)
	elif kind in ["research"]:
		size = Vector3(1.04,.91,1.04)
	elif kind == "decor":
		size = Vector3(.60,.88,.60)
	# Source GLBs have their working side along +X. Turn it into +Z
	# (towards the aisle in the default rear worktop row).
	var scene: PackedScene = load(preload("visuals.gd").MODELS[id])
	_fit(root,scene,size,Vector3.UP*base,yaw if kind=="cleaner" else yaw-PI/2.0)
	return base + size.y + .015


# Small shared, unlit port mesh. Its direction is the same vector used by
# logistics, rather than relying on the imported model's decorative arrows.
func automation_ports(root: Node3D, directions: Array[Vector2i], height: float) -> Array[MeshInstance3D]:
	if _port_mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point in [Vector3(-.13,0,-.04),Vector3(.13,0,-.04),Vector3(0,0,.13),
			Vector3(-.045,0,-.13),Vector3(.045,0,-.13),Vector3(.045,0,-.04),
			Vector3(-.045,0,-.13),Vector3(.045,0,-.04),Vector3(-.045,0,-.04)]:
			surface.add_vertex(point)
		_port_mesh = surface.commit()
		_port_material = StandardMaterial3D.new()
		_port_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_port_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_port_material.albedo_color = Color("ffdc72")
		_port_alternate_material=_port_material.duplicate()
		_port_alternate_material.albedo_color=Color("74dfef")
	var ports: Array[MeshInstance3D] = []
	for direction in directions:
		var arrow := MeshInstance3D.new()
		arrow.name = "OutputPort%d" % ports.size()
		arrow.mesh = _port_mesh
		arrow.material_override = _port_material
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.position = Vector3(direction.x*.42,height+.04,direction.y*.42)
		arrow.rotation.y = atan2(direction.x,direction.y)
		root.add_child(arrow)
		ports.append(arrow)
	return ports
