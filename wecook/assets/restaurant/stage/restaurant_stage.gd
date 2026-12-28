extends Node3D
## Static street-facing restaurant art, independent of editable furniture,
## chef physics, route planning and room state. Small parts share meshes.

const SURFACE := preload("res://assets/restaurant/stage/surface.gdshader")
const SHOP_A := preload("res://assets/map/LS_CS_SHOP_A.glb")
const SHOP_B := preload("res://assets/map/LS_CS_SHOP_B.glb")
const TREE := preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const FLOWER := preload("res://assets/map/LS_PROP_FLOWER.glb")
const BENCH := preload("res://assets/map/LS_DL_CMP_BENCH.glb")
const LAMP := preload("res://assets/map/LS_PROP_LAMP.glb")
const WINDOW := preload("res://assets/shared/architecture/harbour_window.tscn")
const Props := preload("res://modes/restaurant/world/kitchen_item_view.gd")

var parts: Dictionary = {}


func _ready() -> void:
	# Raised cutaway building, surrounding pavement and street. All are
	# decorative; the owning dining room keeps the original hit shapes.
	_box(Vector3(0, -.52, 0), Vector3(68, .25, 58), "515f60")
	_floor(Vector3(0, -.392, 0), Vector2(68, 58), 3, "5f6e6d", "4e605e", "4d5857")
	_box(Vector3(0, -.29, 0), Vector3(20.4, .35, 15.0), "857b6e")
	_box(Vector3(0, -.11, 0), Vector3(20.6, .09, 15.2), "c5b8a1")
	_floor(Vector3(0, -.064, 0), Vector2(20.6, 15.2), 2, "a59b88", "948b7c", "6c665b")
	_box(Vector3(0, -.106, 0), Vector3(15.84, .20, 11.0), "66564a")
	_floor(Vector3(0, .0005, -2.7), Vector2(15.6, 5.4), 0, "b9c0ae", "91aaa0", "747f76")
	_floor(Vector3(0, .0005, 2.7), Vector2(15.6, 5.4), 1, "a17b58", "886349", "654e3c")
	_box(Vector3(0, .004, 0), Vector3(15.6, .012, .075), "8a6c4d")
	# Plaster above teal wainscot. Sill and window rhythm make the original
	# rear wall visually legible without changing its height or collision.
	_box(Vector3(0, .29, -5.55), Vector3(16, .58, .3), "3d6966")
	_box(Vector3(0, 1.22, -5.55), Vector3(16, 1.28, .3), "b9b29e")
	_box(Vector3(0, .61, -5.35), Vector3(16, .10, .16), "81694d")
	_box(Vector3(0, 1.89, -5.55), Vector3(16, .18, .42), "67533d")
	for x in [-6.6, -3.3, 0, 3.3, 6.6]:
		_box(Vector3(x, 1.22, -5.35), Vector3(.12, 1.24, .13), "8e7860")
		_box(Vector3(x, 1.78, -5.26), Vector3(.23, .11, .20), "a78b66")
	for x in range(-7, 8):
		_box(Vector3(float(x), .26, -5.34), Vector3(.045,.45,.035), "335854")
	_box(Vector3(0, 1.72, -5.30), Vector3(15.65,.085,.16), "7a5f45")
	for x in [-4.95, -1.65, 1.65, 4.95]:
		_model(WINDOW, Vector3(x, .29, -5.34), .62)
	# Cutaway sides expose the playable floor. Low frontage and a clear
	# central door maintain the original customer-entry silhouette.
	for side in [-1, 1]:
		_box(Vector3(side * 7.93, .27, 0), Vector3(.27, .55, 11), "3a6863")
		_box(Vector3(side * 7.93, .58, 0), Vector3(.38, .13, 11), "73523b")
		_box(Vector3(side * 4.58, .16, 5.49), Vector3(6.78, .32, .24), "a57c5d")
		_box(Vector3(side * 4.58, .35, 5.49), Vector3(6.78, .13, .30), "73523b")
		for z in [-4.4, -1.45, 1.45, 4.4]:
			_box(Vector3(side * 7.93, .31, z), Vector3(.34, .62, .18), "a8a18b")
		for x in [2.15, 3.57, 5.0, 6.22, 7.45]:
			_box(Vector3(side*x, .25, 5.49), Vector3(.18, .50, .32), "b7a18a")
		_box(Vector3(side * 8.0, .48, -5.55), Vector3(.41, .96, .41), "6c5640")
		# Squared masonry plinth with a darker water-table band, plus
		# ornamental skirting kept entirely on the edge of the cutaway.
		_box(Vector3(side*8.06,-.01,0),Vector3(.20,.12,10.87),"9b8970")
		for z in range(-5, 6):
			_box(Vector3(side*8.18,-.22,float(z)),Vector3(.035,.24,.055),"766b60")
		_box(Vector3(side*10.41,-.15,0),Vector3(.14,.25,14.95),"b1a387")
		# Existing facade models, still outside the walkable rectangle.
		Props.model("THEME_CITY_LAMP", self, Vector3(9.05 * side, -.06, 4.95), 2.25)
		Props.model("THEME_CITY_PLANTER", self, Vector3(2.36 * side, -.06, 6.08), 2.05)
		Props.model("PLANT_B", self, Vector3(9.12 * side, -.06, -4.1), 2.65)
		Props.model("THEME_CITY_POSTER", self, Vector3(6.59 * side, .39, -5.25), 1.7, 90)
		for z in [-1.15, 1.15, 3.35]:
			Props.model("THEME_CITY_PLANTER", self, Vector3(9.0 * side, -.06, z), 2.28, 90)
		for x in range(2, 6):
			Props.model("THEME_CITY_AWNING", self, Vector3(x * side * 1.32, 1.43, -5.92), 1.48)
		# Street-side garden beds and small neighbouring shops; all beyond
		# the original restaurant slab. Reuse shared co-op town props.
		_box(Vector3(side*12.1, -.26, .0), Vector3(2.7, .26, 12.1), "a99d87")
		_floor(Vector3(side*12.1, -.127, 0), Vector2(2.5, 11.9), 2, "9d9c83", "b1ab93", "767463")
		for z in [-3.15, 3.0]:
			_box(Vector3(side*11.95, -.02, z), Vector3(1.9,.30,2.3), "b8a78d")
			_box(Vector3(side*11.95, .14, z), Vector3(1.72,.04,2.1), "6f855f")
			_model(BUSH, Vector3(side*12.23, .16, z-.42), .66)
			for q in [-.55, 0.15, .65]:
				_model(FLOWER, Vector3(side*11.63,.17,z+q), .68, side*.35)
		_model(TREE, Vector3(side*13.05, -.12, 1.65), 1.10, side*.3)
		_model(BENCH, Vector3(side*11.82, -.12, .28), 1.03, -side*PI*.5)
		_model(LAMP, Vector3(side*10.75, -.12, 6.55), .72)
		_model(BUSH, Vector3(side*10.96, -.12, 7.35), .62)
		_model(FLOWER, Vector3(side*10.59, -.12, 7.07), .67)
		_box(Vector3(side*12.2,-.332,8.72), Vector3(.055,.014,1.1), "8d9589")
		_model(SHOP_A if side == -1 else SHOP_B, Vector3(side*12.05, -.37, -7.7), 1.28, side*.13)
	# Warm entry apron; street paving, curb and inset crosswalk run below
	# the door, with one unobstructed centreline.
	_box(Vector3(0,-.035,6.12),Vector3(2.25,.10,1.24),"a3684d")
	_box(Vector3(0,-.073,7.0),Vector3(2.42,.13,.60),"c6b498")
	_box(Vector3(0,-.20,8.22),Vector3(27,.16,1.12),"b0a790")
	_floor(Vector3(0,-.118,8.22),Vector2(27,1.12),2,"a79f8c","91897b","69685f")
	for x in [-1.2,-.6,0,.6,1.2]:
		_box(Vector3(x,-.38,9.38),Vector3(.24,.012,1.25),"c8c6b5")
	Props.model("CLOCK", self, Vector3(0,1.34,-5.27), 1.65)
	Props.model("MENU_BOARD", self, Vector3(-3.27,-.06,6.1), 2.1,20)
	_flush()


func _floor(pos: Vector3, size: Vector2, kind: int, a: String, b: String, grout: String) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("surface_kind", kind)
	mat.set_shader_parameter("color_a", Color(a))
	mat.set_shader_parameter("color_b", Color(b))
	mat.set_shader_parameter("grout", Color(grout))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	add_child(node)


func _box(pos: Vector3, size: Vector3, tint: String) -> void:
	if not parts.has(tint):
		parts[tint] = []
	parts[tint].append(Transform3D(Basis.IDENTITY.scaled(size), pos))


func _model(scene: PackedScene, pos: Vector3, factor: float, yaw := 0.0) -> void:
	var node := scene.instantiate() as Node3D
	node.position = pos
	node.scale = Vector3.ONE * factor
	node.rotation.y = yaw
	add_child(node)


func _flush() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	for tint in parts:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = .84
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = parts[tint].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i, parts[tint][i])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = instances
		batch.material_override = mat
		add_child(batch)
	parts.clear()
