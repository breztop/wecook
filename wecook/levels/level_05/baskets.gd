extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const PITCH := 1.18
@onready var burner: Device = $Valve
var glow: OmniLight3D


func _ready() -> void:
	var large := _rig($Port, 9)
	var small := _rig($Starboard, 5)
	_flag(large, -1, $Port.extent.x)
	_flag(small, 1, $Starboard.extent.x)
	_ballast(small)
	large.batch_details(3.0)
	small.batch_details(3.0)
	_nozzle()
	for station in $"../Stations".get_children():
		var worktop := station.get_node_or_null("Visual/Honey") as MeshInstance3D
		if worktop:
			worktop.material_override = large.paint("a6562b")
			for side in [-1, 1]:
				var handle := station.get_node_or_null("Visual/Brass%d" % side) as MeshInstance3D
				if handle:
					handle.material_override = large.paint("ddc19d")
	for balloon in $"../Silhouette".get_children():
		var guests := Art.new()
		balloon.add_child(guests)
		for side in [-1, 1]:
			var at := Vector3(side * 0.2, -2.29, 0)
			guests.orb(at, Vector3(0.32, 0.42, 0.31), "e64931" if side == 1 else "3b8cb7")
			guests.orb(at + Vector3.UP * 0.26, Vector3.ONE * 0.31, "ffcc89")
			guests.orb(at + Vector3.UP * 0.35, Vector3(0.33, 0.22, 0.34), "512832")


# Keep the burner out of throw landing searches even when the valve is off.
func support(point: Vector3) -> Piece:
	var d := (point - burner.position).abs()
	if maxf(d.x, d.z) < PITCH * 0.5:
		return null
	return super.support(point)


func seek(seconds: float) -> void:
	var was_active := burner.active_fire
	super.seek(seconds)
	glow.light_energy = (3.8 if burner.active_fire else 1.1) + 0.21 * sin(seconds * 16)
	if burner.active_fire and not was_active:
		$"../..".effects.sound.emit(&"sizzle")


func _nozzle() -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(PITCH, 0.88, PITCH)
	collider.shape = shape
	collider.position.y = 0.44
	body.add_child(collider)
	burner.add_child(body)
	var art := burner.art
	art.box(Vector3.UP * 0.35, Vector3(1.1, 0.7, 1.1), "483637")
	for y in [0.12, 0.63]:
		art.box(Vector3.UP * y, Vector3(1.16, 0.08, 1.16), "b48047")
	for side in [-1, 1]:
		var offset := Vector3(side * 0.23, 0.36, 0.54)
		art.orb(offset, Vector3(0.32, 0.57, 0.23), "b22e21")
		art.beam(offset, offset + Vector3(0, 0.69, -0.21), 0.1, "ec5131")
		for i in 4:
			art.ring(Vector3(side * 0.23, 0.98 + 0.068 * i, 0), 0.19, 0.037, "fac36b")
	for child in art.get_children():
		if child is OmniLight3D:
			glow = child


func _rig(deck: Piece, cells: int) -> Art:
	var art := Art.new()
	deck.add_child(art)
	var r := deck.extent.x
	_floorboards(deck.get_node("Surface"), cells)
	_rails(deck, art, cells)
	_envelope(art, r)
	# Plank joints and lashings are local to each basket, including at full travel.
	for row in cells:
		var z := (row - (cells - 1) * 0.5) * PITCH
		for side in [-1, 1]:
			var x: float = side * (r - 0.1)
			for y in [-0.39, -0.23, -0.07]:
				var strip := art.box(Vector3(x, y, z), Vector3(0.23, 0.145, 1.21), "ad6c31")
				strip.rotation.x = 0.065 * (1 if row % 2 else -1)
			art.box(Vector3(z, -0.13, side * r), Vector3(PITCH, 0.27, 0.15), "bb8647")
			var flag := deck.get_node("Rigging/Pennant%d_%d" % [side, row]) as MeshInstance3D
			flag.material_override = art.paint("ba3327" if row % 2 == 0 else "257b56")
			flag.scale.y = 0.55
			flag.position.y = -0.5
			if side == 1:
				art.orb(Vector3(z, -0.43, r + 0.075), Vector3(0.15, 0.15, 0.06), "ffdd81")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var root := Vector3(sx * (r - 0.13), 0, sz * (r - 0.13))
			var knot := root + Vector3.UP * 1.25
			for i in 5:
				art.ring(knot + Vector3.UP * (i * 0.075 - 0.2), 0.18, 0.046, "ffe4a0")
			for dx in [-0.44, 0.55]:
				var tip := knot + Vector3(dx + sx * 0.39, 3.2, sz * 0.64)
				art.beam(knot, tip, 0.093, "ffd78c")
				art.ring(tip, 0.15, 0.034, "72625a").rotation.x = PI / 2
			art.beam(root + Vector3.UP * 0.13, knot + Vector3(-sx * 0.87, 2.2, sz * 0.36), 0.056, "eaba73")
	return art


func _floorboards(surface: Art, cells: int) -> void:
	var width := cells * PITCH
	var colors := ["e4ac61", "eeb971", "e8b164", "dda355", "edb567"]
	for row in cells * 2:
		var z := (row + 0.5 - cells) * PITCH / 2
		var x := -width / 2
		# Half a plank at either end of alternating courses.
		var count := floori(cells * 0.5) + row % 2
		var step := width / floorf(cells * 0.5)
		for i in count:
			var span := step * 0.5 if row % 2 and (i == 0 or i == count - 1) else step
			var shade: String = colors[(row * 3 + i * 7) % colors.size()]
			surface.box(Vector3(x + span / 2, -0.04, z), Vector3(span - 0.018, 0.08, 0.574), shade)
			surface.box(Vector3(x + 0.09, 0.001, z - 0.14), Vector3(0.047, 0.006, 0.047), "945b37")
			x += span


func _rails(deck: Piece, art: Art, cells: int) -> void:
	var r := deck.extent.x - 0.13
	var outer := -1 if cells == 9 else 1
	var gap := PITCH * (2.5 if cells == 9 else 1.5)
	_rail(deck, art, Vector3(outer * r, 0.79, 0), r * 2, true)
	for side in [-1, 1]:
		# Leave the inner edges clear on both sides of the central bench.
		var z: float = side * (r + gap) * 0.5
		_rail(deck, art, Vector3(-outer * r, 0.79, z), r - gap, true)
		var y := 0.41 if side == 1 else 0.89
		if cells == 5 and side == 1:
			# The service window occupies columns two and three.
			_rail(deck, art, Vector3(-2.36, y, r), 1.05, false)
			_rail(deck, art, Vector3(1.71, y, r), 2.23, false)
		else:
			_rail(deck, art, Vector3(0, y, side * r), r * 2, false)


func _rail(deck: Piece, art: Art, center: Vector3, length: float, along_z: bool) -> void:
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.15
	log_mesh.bottom_radius = 0.15
	log_mesh.height = length
	log_mesh.radial_segments = 12
	var tilt := Vector3(PI / 2, 0, 0) if along_z else Vector3(0, 0, PI / 2)
	var axis := Vector3.BACK if along_z else Vector3.RIGHT
	var size := Vector3(0.19, center.y, length) if along_z else Vector3(length, center.y, 0.19)
	var base := center * Vector3(1, 0.5, 1)
	art.box(base, size, "955329")
	art.shape(log_mesh, center, "edc28c").rotation = tilt
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = base
	deck.get_node("Floor").add_child(collider)
	var knots := maxi(1, roundi(length / 1.07))
	for i in knots:
		var at := center + axis * ((i + 0.5) / knots - 0.5) * length
		for turn in 2 + i % 2:
			var cord := art.ring(at + axis * (turn - 0.5) * 0.075, 0.174, 0.039, "ffc669")
			cord.rotation = tilt
			cord.rotate_y(0.15 * sin(i + turn))


func _flag(art: Art, side: int, radius: float) -> void:
	var root := Vector3(side * (radius - 0.09), 0.83, -radius + 0.86)
	var top := root + Vector3(side * 1.09, 1.95, 0)
	art.beam(root, top, 0.094, "743a23")
	var cloth := Art.new()
	art.add_child(cloth)
	cloth.position = top + Vector3(side * 0.31, -0.55, 0.03)
	cloth.rotation = Vector3(-0.54, -side * 0.33, -side * 0.21)
	cloth.box(Vector3.ZERO, Vector3(1.13, 1.02, 0.035), "ffdc91")
	cloth.box(Vector3.UP * 0.51, Vector3(1.27, 0.066, 0.073), "693b2e")
	var carrot := CylinderMesh.new()
	carrot.top_radius = 0.185
	carrot.bottom_radius = 0.022
	carrot.height = 0.61
	carrot.radial_segments = 9
	cloth.shape(carrot, Vector3(0.07, -0.084, 0.055), "ff6e16").rotation.z = 0.78
	for i in range(-1, 2):
		var leaf := cloth.orb(Vector3(-0.25 + i * 0.093, 0.24 + i * 0.062, 0.08),
			Vector3(0.13, 0.28, 0.09), "659834" if i else "38783e")
		leaf.rotation.z = 0.78 - i * 0.71


func _envelope(art: Art, radius: float) -> void:
	# Keep the fabric above the rear rail to leave a clear view of the stations.
	var at := Vector3(0, 4.12, -radius + 0.58) if radius > 4.0 else Vector3(0, 5.42, -radius - 0.7)
	var span := radius * 0.8
	art.orb(at, Vector3(span * 2, 1.86, 2.74), "efd7ac")
	for i in range(-3, 4):
		var center := at + Vector3(i * span / 4, 0.42 + abs(i) * 0.064, 0.24)
		art.orb(center, Vector3(span * 0.62, 2.15, 2.85), "ca3535" if i % 2 else "f7ac38")
	for side in [-1, 1]:
		var knot := at + Vector3(side * span * 0.71, -0.61, 0.68)
		art.beam(knot, Vector3(side * (radius - 0.13), 1.22, -radius + 0.13), 0.105, "ffcd74")
		for loop in 3:
			art.ring(knot + Vector3.RIGHT * loop * 0.092, 0.23, 0.052, "efb85f").rotation.z = PI / 2


func _ballast(art: Art) -> void:
	var at := Vector3(0, -0.64, 3.13)
	art.ring(at, 0.38, 0.13, "df3924").rotation.x = PI / 2
	for side in [-1, 1]:
		art.box(at + Vector3.RIGHT * side * 0.38, Vector3(0.27, 0.21, 0.25), "fffbe2")
		var bag := at + Vector3(side * 1.59, -0.57, -0.11)
		art.beam(bag, bag + Vector3.UP * 1.28, 0.058, "ebc78a")
		art.orb(bag, Vector3(0.6, 0.78, 0.52), "c78741")
		art.ring(bag + Vector3.UP * 0.32, 0.11, 0.041, "f9d584")
