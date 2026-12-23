extends "res://kitchen/world/campaign_deck.gd"

const PLANKS := ["e4ad62", "f3bf78", "da9d53", "ebb46a", "e9ab60"]
var propeller: Node3D


# CampaignDeck creates the moving floor and calls this with the basket footprint.
func _wood(size: Vector3) -> void:
	var width := size.x
	for row in tiles.y * 2:
		var z := (row + 0.5) * PITCH * 0.5 - extent.y
		var x := -extent.x
		var count := 0
		while x < extent.x - 0.001:
			var span := minf(extent.x - x, (1.1 if row % 2 and count == 0 else 2.2) * PITCH)
			art.box(Vector3(x + span * 0.5, -0.04, z), Vector3(span - 0.017, 0.08, 0.574),
				PLANKS[(row * 3 + count) % PLANKS.size()])
			x += span
			count += 1
	# Woven sides, with a bound lip at the open crossings.
	for side in [-1, 1]:
		var x: float = side * (extent.x - 0.09)
		var z: float = side * (extent.y - 0.09)
		art.box(Vector3(x, -0.28, 0), Vector3(0.21, 0.59, size.z), "ce762b")
		for layer in 5:
			art.box(Vector3(0, -0.12 - layer * 0.18, z), Vector3(width, 0.17, 0.24),
				"9e5928" if layer % 2 else "b67034")
		for i in tiles.x * 2:
			art.box(Vector3((i + 0.5) * PITCH * 0.5 - extent.x, -0.48, z + side * 0.12),
				Vector3(0.105, 0.85, 0.06), "844023")
		_rail(Vector3(0, 0, z), width - 0.18, false, 0.85 if side == -1 else 0.47)
		if (side < 0 and tiles.x == 5) or (side > 0 and tiles.x == 9):
			_rail(Vector3(x, 0, 0), size.z - 0.18, true, 0.59)
		else:
			for end in [-1, 1]:
				_rail(Vector3(x, 0, end * (extent.y - 0.56)), 1.01, true, 0.71)
		_rig(x)
	_buoy()
	if tiles.x == 5:
		_grille(Vector3(0.19, 0, 0))
	elif tiles.x == 9:
		_grille(Vector3(2.5 * PITCH, 0, -2.5 * PITCH))
		_rotor()
	else:
		art.box(Vector3(-0.2, 0.012, 0.04), Vector3(3.34, 0.024, 0.36), "f8cf86").rotation.y = 0.78


func _rail(at: Vector3, span: float, along_z: bool, height: float) -> void:
	var axis := Vector3.BACK if along_z else Vector3.RIGHT
	var tilt := Vector3(PI / 2, 0, 0) if along_z else Vector3(0, 0, PI / 2)
	var size := Vector3(0.18, height, span) if along_z else Vector3(span, height, 0.18)
	var wall := at + Vector3.UP * height * 0.5
	art.box(wall, size, "965428")
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = size
	collider.position = wall
	$Floor.add_child(collider)
	var rim := CylinderMesh.new()
	rim.height = span
	rim.top_radius = 0.15
	rim.bottom_radius = 0.15
	rim.radial_segments = 12
	var center := at + Vector3.UP * height
	art.shape(rim, center, "f1cb97").rotation = tilt
	var knots := maxi(1, roundi(span / 1.68))
	for i in knots:
		var knot := center + axis * span * ((i + 0.5) / knots - 0.5)
		for j in range(-1, 2):
			art.ring(knot + axis * 0.085 * j, 0.172, 0.043, "ffcf74").rotation = tilt


func _rig(x: float) -> void:
	var anchor := Vector3(x, 0.84, -extent.y + 0.12)
	for i in 2:
		var start := anchor + Vector3.RIGHT * (0.09 * i)
		var tip := start + Vector3(signf(x) * 0.64, 7.9, -1.34)
		ropes.beam(start, tip, 0.091, "d59540" if i else "ffda91")
	if tiles.x == 9:
		ropes.beam(anchor, Vector3(x * 0.32, 5.1, -extent.y - 0.1), 0.09, "c88e42")
	else:
		var bag := Vector3(x * 0.73, -0.96, extent.y + 0.21)
		ropes.beam(bag, bag + Vector3.UP * 1.43, 0.06, "ffd480")
		art.orb(bag, Vector3(0.56, 0.68, 0.48), "af6a35")
		art.ring(bag + Vector3.UP * 0.28, 0.12, 0.046, "ffce7e")


func _buoy() -> void:
	var at := Vector3(0, -0.49, extent.y + 0.16)
	art.ring(at, 0.37, 0.114, "e54627").rotation.x = PI / 2
	for i in 4:
		var point := at + Vector3.RIGHT.rotated(Vector3.FORWARD, i * PI / 2) * 0.37
		art.box(point, Vector3(0.24, 0.22, 0.24), "fff7df")
	if tiles.x == 5:
		for side in [-1, 1]:
			var flag := at + Vector3(side * 1.46, 0, 0.05)
			art.box(flag, Vector3(0.95, 1.08, 0.05), "bc3740")
			for angle in [-0.68, 0.68]:
				art.box(flag + Vector3.BACK * 0.04, Vector3(0.052, 0.76, 0.031), "ffe2b1").rotation.z = angle


func _grille(at: Vector3) -> void:
	# A flush, walkable hatch, with two recessed lifting rings.
	art.box(at, Vector3(2.39, 0.034, 2.39), "f6d597")
	art.box(at + Vector3.UP * 0.021, Vector3(2.23, 0.023, 2.23), "48352e")
	for i in range(-2, 3):
		var tone := "dfd6bd" if absi(i) == 2 else "a49a82"
		art.box(at + Vector3(i * 0.535, 0.045, 0), Vector3(0.095, 0.04, 2.23), tone)
		art.box(at + Vector3(0, 0.048, i * 0.535), Vector3(2.23, 0.04, 0.095), tone)
	for side in [-1, 1]:
		art.ring(at + Vector3(-0.81, 0.076, side * 0.78), 0.171, 0.039, "eee6cc")


func _rotor() -> void:
	propeller = Node3D.new()
	propeller.position = Vector3(0, -1.46, extent.y + 1.32)
	propeller.rotation.x = PI / 2
	art.add_child(propeller)
	art.beam(Vector3(0, -0.52, extent.y), propeller.position, 0.56, "74352a")
	art.orb(propeller.position, Vector3(1.08, 0.92, 1.08), "9e4220")
	for i in 4:
		var blade := Art.new()
		propeller.add_child(blade)
		blade.rotation.z = i * PI / 2
		blade.box(Vector3(0, 1.7, 0), Vector3(0.91, 2.54, 0.13), "b32124").rotation.y = 0.39
		blade.box(Vector3(0, 2.89, 0), Vector3(0.97, 0.18, 0.18), "ffe6b6").rotation.y = 0.39
		blade.box(Vector3(0.46, 1.66, -0.17), Vector3(0.11, 2.87, 0.14), "7a3923")


func seek(seconds: float) -> void:
	super.seek(seconds)
	if propeller:
		propeller.rotation.z = seconds * 1.54
