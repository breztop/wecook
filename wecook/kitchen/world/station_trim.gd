extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const BRASS := "ffb634"
const LAGOON := "19ad9d"
const RED := "e9483c"

var burner: MeshInstance3D
var _belt: Array[MeshInstance3D] = []
var _plunger: MeshInstance3D
var _span := 1.18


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


func _part(shape: PrimitiveMesh, at: Vector3, tone: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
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


func market(stock: State.Item) -> void:
	var color := "72ac43"
	if stock in [State.Item.FISH, State.Item.SHRIMP]:
		color = "3ba6bd"
	elif stock in [State.Item.CHICKEN, State.Item.BEEF]:
		color = RED
	elif stock in [State.Item.RICE, State.Item.PASTA, State.Item.WRAP]:
		color = "e59126"
	_box(Vector3(0, 0.73, 0), Vector3(1.04, 0.05, 1.04), "ffe4a7")
	for side in [-1, 1]:
		_box(Vector3(0, 0.69, side * 0.555), Vector3(1.09, 0.14, 0.045), color)
		_box(Vector3(side * 0.54, 0.78, 0), Vector3(0.055, 0.065, 1.12), "de924a")
		for end in [-1, 1]:
			_disc(Vector3(side * 0.53, 0.816, end * 0.51), 0.076, 0.033, BRASS)
	_box(Vector3(0, 0.6, 0.587), Vector3(0.44, 0.24, 0.04), "fff2c2")
	for i in 3:
		_box(Vector3((i - 1) * 0.092, 0.6, 0.615), Vector3(0.053, 0.14, 0.02), color).rotation.z = -0.32


# A two-cell pass keeps both independent reach targets on moving floors.
# The first section owns the continuous worktop and the moving dish.
func service_counter(style: int, section: int) -> void:
	if section == 2:
		return
	_span = 2.36 if section == 1 else 1.18
	var mid := (_span - 1.18) / 2
	_box(Vector3(mid, 0.878, 0), Vector3(_span, 0.102, 1.14), "233e50")
	for side in [-1, 1]:
		_box(Vector3(mid, 0.94, side * 0.51), Vector3(_span, 0.116, 0.12), "e6ece3")
		_box(Vector3(mid, 0.91, side * 0.58), Vector3(_span, 0.074, 0.041), RED)
		for edge in [-1, 1]:
			var x: float = mid + edge * (_span * 0.5 - 0.09)
			_disc(Vector3(x, 1.005, side * 0.513), 0.083, 0.037, BRASS)
	if style == 1:
		for i in (16 if section == 1 else 8):
			var slat := _box(Vector3(i * 0.1475 - 0.51, 0.948, 0), Vector3(0.131, 0.046, 0.86), "527087" if i % 2 else "40586d")
			_belt.append(slat)
		for i in (2 if section == 1 else 1):
			for side in [-1, 1]:
				_box(Vector3(i * 1.18, 0.979, side * 0.098), Vector3(0.082, 0.02, 0.27), BRASS).rotation.y = -side * 0.66
		return
	_box(Vector3(mid, 0.947, 0), Vector3(_span - 0.06, 0.045, 0.86), "c86039")
	for i in 4:
		_box(Vector3(mid, 0.973, (i - 1.5) * 0.2), Vector3(_span - 0.08, 0.012, 0.18), "e99b55")
	var base := Vector3(-0.34, 1.01, -0.25)
	_disc(base, 0.43, 0.074, "442537")
	var bell := SphereMesh.new()
	bell.radius = 0.19
	bell.height = 0.19
	bell.is_hemisphere = true
	_part(bell, base + Vector3.UP * 0.044, BRASS)
	_disc(base + Vector3.UP * 0.053, 0.414, 0.038, "ffe480")
	_disc(base + Vector3.UP * 0.24, 0.058, 0.088, "683846")
	_plunger = _box(base + Vector3.UP * 0.294, Vector3(0.15, 0.045, 0.15), RED)


func dispatch(dish: State.Item) -> void:
	if dish not in State.PLATE_MASK:
		return
	var view := preload("res://kitchen/world/kitchen_item_view.gd").new()
	add_child(view)
	view.show_item(dish)
	view.position = Vector3(0.12, 0.997, 0.06)
	var tween := view.create_tween()
	if _plunger:
		tween.tween_property(_plunger, "position:y", 1.24, 0.065)
		tween.tween_property(_plunger, "position:y", 1.304, 0.14).set_trans(Tween.TRANS_BACK)
		tween.tween_property(view, "position:y", 1.28, 0.2)
	else:
		tween.tween_property(view, "position:x", _span - 0.84, _span * 0.35)
	tween.tween_property(view, "scale", Vector3.ZERO, 0.15)
	tween.tween_callback(view.queue_free)


func _process(delta: float) -> void:
	if _belt.is_empty():
		set_process(false)
		return
	for slat in _belt:
		slat.position.x = wrapf(slat.position.x + delta * 0.78, -0.59, _span - 0.59)
