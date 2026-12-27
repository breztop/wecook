extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const SKY := preload("res://levels/shared/skyline.tscn")
const TABLE := preload("res://assets/furniture/furnishings/FU_TABLE_ROUND.glb")
const EXTINGUISHER := preload("res://assets/equipment/utensils/K_FIRE_EXTINGUISHER.glb")

@onready var burners: Array[Device] = [$PortValve, $Valve]
var scenery := Art.new()
var balloons: Node3D


func _ready() -> void:
	add_child(scenery)
	var district := SKY.instantiate()
	scenery.add_child(district)
	district.get_node("Foreground").hide()
	balloons = district.get_node("Silhouette")
	balloons.get_node("Aerostat-1").position = Vector3(-6.46, -0.91, -7.32)
	balloons.get_node("Aerostat-1").scale = Vector3.ONE * 0.92
	balloons.get_node("Aerostat1").position = Vector3(12.7, -1.74, -6.81)
	balloons.get_node("Distant-1").position = Vector3(-2.56, -1.94, -11.44)
	balloons.get_node("Distant1").position = Vector3(4.25, -1.9, -10.7)
	_terrace()
	for burner in burners:
		_burner(burner)
	for station in $"../Stations".get_children():
		var surface := station.get_node_or_null("Visual/Honey") as MeshInstance3D
		if surface:
			surface.material_override = scenery.paint("764229")
	scenery.prop(EXTINGUISHER, $"../Stations/NorthSide".position + Vector3(-0.34, 1.24, -0.28), 0.79, 0.4)


func seek(seconds: float) -> void:
	super.seek(seconds)
	balloons.position = Vector3(0.62 * sin(seconds * 0.27), 0.23 * sin(seconds * 0.65), 0)


func support(point: Vector3) -> Piece:
	for burner in burners:
		var d := (point - burner.position).abs()
		if maxf(d.x, d.z) < Deck.PITCH * 0.5:
			return null
	return super.support(point)


func _burner(burner: Device) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(Deck.PITCH, 0.88, Deck.PITCH)
	collider.position.y = 0.44
	body.add_child(collider)
	burner.add_child(body)
	var art := burner.art
	art.box(Vector3.UP * 0.36, Vector3(1.14, 0.72, 1.14), "63332b")
	for y in [0.14, 0.68]:
		art.box(Vector3.UP * y, Vector3(1.17, 0.09, 1.17), "d48d42")
	var coils := Art.new()
	burner.add_child(coils)
	for side in [-1, 1]:
		for turn in 5:
			coils.ring(Vector3(side * 0.235, 0.98 + 0.072 * turn, 0), 0.18, 0.041, "c97933")
	coils.batch_details(0.0)


func _terrace() -> void:
	# The tables sit outside the playable space, alongside the two-cell pass.
	var terrace := Art.new()
	scenery.add_child(terrace)
	terrace.position = Vector3(-12.74, -0.43, -0.3)
	terrace.box(Vector3.DOWN * 0.37, Vector3(4.02, 0.64, 13.5), "6d3624")
	for row in 22:
		terrace.box(Vector3(0, 0, (row - 10.5) * 0.61), Vector3(4.02, 0.12, 0.59),
			"944823" if row % 2 else "af6437")
	for side in [-1, 1]:
		terrace.box(Vector3(side * 1.9, 0.35, 0), Vector3(0.2, 0.74, 13.5), "843d23")
		terrace.beam(Vector3(side * 1.9, 0.8, -6.75), Vector3(side * 1.9, 0.8, 6.75), 0.18, "ffda91")
		for z in [-6.5, -1.4, 5.9]:
			var foot := Vector3(side * 1.9, 0, z)
			terrace.beam(foot, foot + Vector3(side * 0.51, 6.4, -1.1), 0.11, "f7c973")
	for i in 4:
		var at := Vector3(0.23, 0.52, -5.4 + i * 3.29)
		terrace.prop(TABLE, at, 1.78)
		for x in range(-2, 3):
			for z in range(-2, 3):
				if x*x + z*z <= 5:
					terrace.box(at + Vector3(x * 0.32, 0.5, z * 0.32), Vector3(0.32, 0.04, 0.32),
						"ee8a79" if (x + z) % 2 else "fff7dc")
		for side in [-1, 1]:
			var guest := at + Vector3(0.05, 0.25, side * 1.12)
			terrace.orb(guest, Vector3(0.74, 0.82, 0.74), "42936a" if side == 1 else "dc5633")
			terrace.orb(guest + Vector3.UP * 0.59, Vector3.ONE * 0.63, "ffc392")
			terrace.orb(guest + Vector3.UP * 0.78, Vector3(0.67, 0.42, 0.68), "5e3727")
	terrace.batch_details(4.0)
