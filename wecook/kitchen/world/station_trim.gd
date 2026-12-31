extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const Ingredients := preload("res://ui/ingredient_icons.gd")
const BRASS := "ffb634"
const LAGOON := "19ad9d"
const RED := "e9483c"

var burner: MeshInstance3D
var _belt: Array[MeshInstance3D] = []
var _plunger: MeshInstance3D
var _bell_height := 0.0
const BELT_SPEED := 0.78
const BELT_HALF := 0.46
var _outfeed := 0.0


func dress(kind: State.Kind) -> void:
	match kind:
		State.Kind.STOVE, State.Kind.RANGE, State.Kind.PAN, State.Kind.FRYER:
			# The glowing ring sits between the stove top and pan.
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.392
			hoop.outer_radius = 0.472
			burner = _part(hoop, Vector3(0, 0.934, 0), "ff6938")
			burner.material_override.emission_enabled = true
			burner.material_override.emission = Color("ff592e")
			burner.visible = false
			if not OS.has_feature("android") or Engine.max_fps != 30:
				var firelight := OmniLight3D.new()
				firelight.light_color = Color("#ff872f")
				firelight.light_energy = 0.42
				firelight.omni_range = 1.55
				firelight.position.y = 0.24
				burner.add_child(firelight)
			if kind == State.Kind.RANGE:
				# The resting trivet remains visible under the pot when the flame is off.
				var trivet := TorusMesh.new()
				trivet.inner_radius = 0.368
				trivet.outer_radius = 0.412
				trivet.rings = 32
				trivet.ring_segments = 8
				_part(trivet, Vector3.UP * 0.906, "91999d")
		State.Kind.COUNTER:
			_stripe(LAGOON)
			_bottle(preload("res://assets/ingredients/bottle/F_BOTTLE_KETCHUP_RAW.glb"), -0.64, 2.62)
			_bottle(preload("res://assets/ingredients/bottle/F_BOTTLE_MUSTARD_RAW.glb"), -0.45, 2.19)
		State.Kind.PLATES:
			_stripe(BRASS)
			_disc(Vector3(0, 0.874, 0), 0.86, 0.025, LAGOON)
		State.Kind.PREP:
			_stripe(RED)


func _bottle(scene: PackedScene, x: float, factor: float) -> void:
	var bottle := scene.instantiate() as Node3D
	bottle.position = Vector3(x, 0.876, -0.35)
	bottle.scale = Vector3.ONE * factor
	add_child(bottle)


func _stripe(tone: String) -> void:
	var plank := BoxMesh.new()
	plank.size = Vector3(1.62, 0.092, 0.052)
	_part(plank, Vector3(0, 0.763, 0.573), tone)
	for side: int in [-1, 1]:
		var cap := SphereMesh.new()
		cap.radius = 0.031
		cap.height = 0.062
		_part(cap, Vector3(side * 0.715, 0.765, 0.598), BRASS)


func _disc(at: Vector3, diameter: float, height: float, tone: String) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = diameter / 2
	disc.bottom_radius = diameter / 2
	disc.height = height
	_part(disc, at, tone)


# All trim dimensions are already authored in the primitive resource itself.
# Reuse identical geometry across counters and across simultaneous kitchens;
# materials and node transforms remain independent. Weak references do not
# keep completed levels' mesh buffers alive.
const PRIMITIVE_CACHE_LIMIT := 256
static var _primitive_meshes: Dictionary = {}


static func _shared_mesh(shape: PrimitiveMesh) -> PrimitiveMesh:
	var key: Array
	if shape is BoxMesh:
		var box := shape as BoxMesh
		key = ["box", box.size, box.subdivide_width, box.subdivide_height, box.subdivide_depth]
	elif shape is CylinderMesh:
		var cylinder := shape as CylinderMesh
		key = ["cylinder", cylinder.top_radius, cylinder.bottom_radius, cylinder.height,
			cylinder.radial_segments, cylinder.rings, cylinder.cap_top, cylinder.cap_bottom]
	elif shape is SphereMesh:
		var sphere := shape as SphereMesh
		key = ["sphere", sphere.radius, sphere.height, sphere.radial_segments, sphere.rings, sphere.is_hemisphere]
	elif shape is TorusMesh:
		var torus := shape as TorusMesh
		key = ["torus", torus.inner_radius, torus.outer_radius, torus.rings, torus.ring_segments]
	else:
		return shape
	var weak: WeakRef = _primitive_meshes.get(key)
	if weak:
		var cached := weak.get_ref() as PrimitiveMesh
		if cached:
			return cached
	elif _primitive_meshes.size() >= PRIMITIVE_CACHE_LIMIT:
		for old in _primitive_meshes.keys():
			if _primitive_meshes[old].get_ref() == null:
				_primitive_meshes.erase(old)
		if _primitive_meshes.size() >= PRIMITIVE_CACHE_LIMIT:
			_primitive_meshes.erase(_primitive_meshes.keys()[0])
	_primitive_meshes[key] = weakref(shape)
	return shape


func _part(shape: PrimitiveMesh, at: Vector3, tone: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _shared_mesh(shape)
	part.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tone)
	mat.roughness = 0.36
	part.material_override = mat
	add_child(part)
	return part


func _box(at: Vector3, size: Vector3, tone: String) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _part(shape, at, tone)


func market(stock: State.Item, stock_scene: PackedScene = null, icon: Texture2D = null) -> void:
	var source := stock_scene if stock_scene != null else ItemView.food_scene(stock)
	var color := "72ac43"
	if stock in [State.Item.FISH, State.Item.SHRIMP, State.Item.CRAB]:
		color = "3ba6bd"
	elif stock in [State.Item.CHICKEN, State.Item.BEEF]:
		color = RED
	elif stock == State.Item.RICE:
		color = LAGOON
	elif stock == State.Item.NORI:
		color = "227355"
	elif stock in [State.Item.PASTA, State.Item.WRAP]:
		color = "e59126"
	var lining := "ffe4a7"
	if stock in [State.Item.FISH, State.Item.SHRIMP, State.Item.CRAB]:
		lining = "9eb5b8"
	elif stock in [State.Item.CHICKEN, State.Item.BEEF]:
		lining = "fff3e1"
	elif color == "72ac43":
		lining = "c3b891"
	_box(Vector3(0, 0.73, 0), Vector3(1.04, 0.05, 1.04), lining)
	if stock == State.Item.NORI:
		for i in 10:
			_box(Vector3((i - 4.5) * 0.1, 0.764, 0), Vector3(0.09, 0.014, 1.0),
					"ae906a" if i % 2 else "c7ae86")
	for side in [-1, 1]:
		_box(Vector3(0, 0.69, side * 0.555), Vector3(1.09, 0.14, 0.045), color)
		# A narrow dark reveal separates the removable insert from its wooden frame.
		for axis in [Vector3.RIGHT, Vector3.BACK]:
			var edge: Vector3 = axis * side
			var lip := _box(edge * 0.495 + Vector3.UP * 0.757, Vector3(0.034, 0.048, 0.998), "77624b")
			var rail := _box(edge * 0.544 + Vector3.UP * 0.78, Vector3(0.072, 0.065, 1.088), "cdac7c")
			if axis == Vector3.BACK:
				lip.rotation.y = PI / 2
				rail.rotation.y = PI / 2
		for end in [-1, 1]:
			_disc(Vector3(side * 0.53, 0.816, end * 0.51), 0.076, 0.033, BRASS)
	# Tilt the enamel label up so it can be read from the overview camera.
	_box(Vector3(0, 0.505, 0.582), Vector3(0.65, 0.405, 0.055), color)
	_box(Vector3(0, 0.505, 0.615), Vector3(0.59, 0.356, 0.024), "fff6d9")
	var texture: Texture2D = icon if icon != null else Ingredients.RAW.get(stock)
	if texture != null:
		var badge := Sprite3D.new()
		badge.name = "IngredientBadge"
		badge.texture = texture
		badge.pixel_size = 0.395 / badge.texture.get_width()
		badge.position = Vector3(0, 0.51, 0.65)
		badge.rotation.x = -0.1
		add_child(badge)
	else:
		# A real raw-food relief for ingredients without a catalogue icon.
		var front := source.instantiate() as Node3D
		add_child(front)
		var front_bounds := ItemView.model_bounds(front)
		front.rotation.x = PI / 2
		front.scale = Vector3.ONE * .34 / maxf(front_bounds.size.x, maxf(front_bounds.size.y, front_bounds.size.z))
		front.position = Vector3(0, .51, .66) - front.basis * front_bounds.get_center()
	# A shallow relief on the side uses the same silhouette as the pickup.
	var sample: Node3D = source.instantiate()
	add_child(sample)
	var bounds := ItemView.model_bounds(sample)
	var side := 1.0 if global_position.x <= 0 else -1.0
	var scale_factor := 0.42 / maxf(bounds.size.x, bounds.size.z)
	sample.rotation.z = -side * PI / 2
	sample.scale = Vector3(scale_factor, 0.065 / bounds.size.y, scale_factor)
	sample.position = Vector3(side * 0.587, 0.46, 0) - sample.basis * bounds.get_center()


func clean_tray() -> void:
	_disc(Vector3(0, 0.869, 0), 0.889, 0.008, "64867f")
	var rim := TorusMesh.new()
	rim.inner_radius = 0.413
	rim.outer_radius = 0.453
	rim.rings = 32
	rim.ring_segments = 8
	_part(rim, Vector3.UP * 0.881, "e1d7bd")


func returns_tray() -> void:
	for i in 7:
		_box(Vector3((i - 3) * 0.114, 0.871, 0), Vector3(0.037, 0.008, 0.78), "92735c")
	# Warm tray and low side rails distinguish returns from the teal clean rack.
	for side in [-1, 1]:
		_box(Vector3(0.47 * side, 0.903, 0), Vector3(0.066, 0.096, 0.93), "925941")
		_box(Vector3(0.47 * side, 0.958, 0), Vector3(0.076, 0.025, 0.94), "e6c19c")
		_box(Vector3(0, 0.66, 0.59 * side), Vector3(0.58, 0.265, 0.038), "925941")
		for edge in [-1, 1]:
			_box(Vector3(edge * 0.073, 0.661, 0.615 * side),
					Vector3(0.213, 0.053, 0.022), "fff1d2").rotation.z = edge * 0.64


# A two-cell pass keeps both independent reach targets on moving floors.
# The first section owns the continuous worktop and the moving dish.
func service_counter(style: int, section: int, outfeed := 0.0) -> void:
	if section == 2:
		return
	var span := 2.36 if section == 1 else 1.18
	var mid := (span - 1.18) / 2
	_outfeed = maxf(outfeed, 0.0) if style == 1 else 0.0
	# Leave the original counter's wood lip and front hatch exposed.
	_box(Vector3(mid, 0.77, 0.579), Vector3(span - 0.04, 0.105, 0.046), RED)
	_box(Vector3(mid, 0.858, -_outfeed * 0.5), Vector3(span - 0.035, 0.04, 1.03 + _outfeed), "492e3b")
	if _outfeed > 0.0:
		# Cantilevered extension over the guest terrace; no new interaction collider.
		_box(Vector3(mid, 0.775, -0.485 - _outfeed * 0.5), Vector3(span - 0.045, 0.125, _outfeed), "713937")
		for edge in [-1, 1]:
			_box(Vector3(mid + edge * (span * 0.5 - 0.045), 0.908, -0.485 - _outfeed * 0.5), Vector3(0.09, 0.08, _outfeed), "fff0cc")
	for side in [-1, 1]:
		var rail_z: float = side * 0.485 - (_outfeed if side < 0 else 0.0)
		_box(Vector3(mid, 0.91, rail_z), Vector3(span, 0.08, 0.085), "fff0cc")
		for edge in [-1, 1]:
			var x: float = mid + edge * (span * 0.5 - 0.08)
			_disc(Vector3(x, 0.96, rail_z), 0.082, 0.025, BRASS)
	# Striped valance over the open serving window, above the rear rail.
	for side in [-1, 1]:
		var x: float = mid + side * (span * 0.5 - 0.066)
		_box(Vector3(x, 1.187, -0.477), Vector3(0.084, 0.57, 0.087), "713937")
		_disc(Vector3(x, 1.01, -0.477), 0.116, 0.10, BRASS)
	# A recess and sill keep the opening visible under the valance.
	_box(Vector3(mid, 1.134, -0.558), Vector3(span - 0.19, 0.407, 0.043), "422e30")
	_box(Vector3(mid, 0.961, -0.446), Vector3(span - 0.184, 0.049, 0.135), "ac7343")
	_box(Vector3(mid, 1.336, -0.506), Vector3(span - 0.126, 0.064, 0.116), "6f3730")
	var stripes := 11 if section == 1 else 5
	var width := span / stripes
	for i in stripes:
		var x := (i + 0.5) * width - 0.59
		var tone := "b63b37" if i % 2 == 0 else "fff3dc"
		_box(Vector3(x, 1.47, -0.454), Vector3(width, 0.09, 0.272), tone).rotation.x = 0.19
		_box(Vector3(x, 1.404, -0.329), Vector3(width, 0.104, 0.046), tone)
		var scallop := CylinderMesh.new()
		scallop.bottom_radius = width * 0.5
		scallop.top_radius = width * 0.5
		scallop.height = 0.045
		scallop.radial_segments = 12
		_part(scallop, Vector3(x, 1.368, -0.329), tone).rotation.x = PI / 2
	if style == 1:
		# Wrap underneath the raised rails at either end of the belt.
		var belt_length := BELT_HALF * 2 + _outfeed
		var slats := ceili(belt_length / (BELT_HALF * 2 / 8))
		var pitch := belt_length / slats
		for i in slats:
			var slat := _box(Vector3(mid, 0.902, (i - (slats - 1) * 0.5) * pitch - _outfeed * 0.5),
					Vector3(span - 0.055, 0.046, pitch - 0.012), "d0d7d2" if i % 2 else "bac7c6")
			_belt.append(slat)
	else:
		for i in 4:
			_box(Vector3(mid, 0.901, (i - 1.5) * 0.217), Vector3(span - 0.055, 0.046, 0.21),
					"fff3d9" if i % 2 else "efe4cd")
		_service_bell(Vector3(-0.349, 0.962, -0.235))
	# Local -Z points through the serving window for every counter orientation.
	for tile in (2 if section == 1 else 1):
		var lane := tile * 1.18 + (0.11 if style == 0 else 0.0)
		for step in [-1, 1]:
			for side in [-1, 1]:
				var stripe := _box(Vector3(lane + side * 0.085, 0.933, step * 0.096),
						Vector3(0.078, 0.014, 0.25), "426570" if style == 1 else "ad5339")
				stripe.rotation.y = PI / 2 - side * 0.72


func _service_bell(base: Vector3) -> void:
	_disc(base, 0.405, 0.068, "442537")
	var bell := SphereMesh.new()
	bell.radius = 0.176
	bell.height = 0.322
	bell.is_hemisphere = true
	_part(bell, base + Vector3.UP * 0.027, BRASS)
	_disc(base + Vector3.UP * 0.047, 0.376, 0.032, "ffe480")
	_disc(base + Vector3.UP * 0.207, 0.057, 0.076, "683846")
	_bell_height = base.y + 0.252
	var top := CylinderMesh.new()
	top.top_radius = 0.072
	top.bottom_radius = 0.064
	top.height = 0.048
	_plunger = _part(top, base + Vector3.UP * 0.252, BRASS)


func dispatch(dish: State.Item) -> void:
	if dish not in State.PLATE_MASK:
		return
	var view := ItemView.new()
	add_child(view)
	view.show_item(dish)
	view.position = Vector3(0.12 if _plunger else 0.0, 0.947, 0.06 if _plunger else 0.17)
	var tween := view.create_tween()
	if _plunger:
		tween.tween_property(_plunger, "position:y", _bell_height - 0.05, 0.065)
		tween.tween_property(_plunger, "position:y", _bell_height, 0.14).set_trans(Tween.TRANS_BACK)
		tween.tween_property(view, "position:z", -0.32, 0.32)
	else:
		tween.tween_property(view, "position:z", -0.32 - _outfeed, (0.49 + _outfeed) / BELT_SPEED)
	tween.tween_property(view, "scale", Vector3.ZERO, 0.15)
	tween.tween_callback(view.queue_free)


func _process(delta: float) -> void:
	if _belt.is_empty():
		set_process(false)
		return
	for slat in _belt:
		slat.position.z = wrapf(slat.position.z - delta * BELT_SPEED, -BELT_HALF - _outfeed, BELT_HALF)

# Common 3D progress meter; callers own the progress and animation policies.
static func configure_meter(meter: MeshInstance3D, at: Vector3) -> void:
	var bar := BoxMesh.new()
	bar.size = Vector3(1.08, 0.08, 0.07)
	meter.mesh = _shared_mesh(bar)
	meter.position = at
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	meter.material_override = paint

static func paint_meter(meter:MeshInstance3D,progress:float,color:Color,shown:bool,interpolated:=false) -> void:
	meter.visible=shown
	if not shown:return
	if not interpolated:
		meter.scale.x=progress
		meter.position.x=.54*(progress-1)
	meter.material_override.albedo_color=color


static func open_crate(visual: Node3D) -> void:
	var lid := visual.find_child("K_INGREDIENT_CRATE_lid", true, false) as Node3D
	if lid:
		lid.hide()
