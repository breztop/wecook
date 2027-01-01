extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const WATER_Y := -0.29
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const ROCK := preload("res://assets/map/LS_ROCK.glb")
const PALM := preload("res://assets/map/LS_DL_BCH_PALM.glb")
const EXTINGUISHER := preload("res://assets/equipment/utensils/K_FIRE_EXTINGUISHER.glb")

@onready var upper: Deck = $ChoppingRaft
@onready var lower: Deck = $FryingRaft
@onready var bridge: Deck = $TestBridge
var art := Art.new()
var water := ShaderMaterial.new()


func _ready() -> void:
	add_child(art)
	var surface := PlaneMesh.new()
	surface.size = Vector2(96, 48)
	water.shader = preload("res://levels/level_07/rapids.gdshader")
	water.set_shader_parameter("half_size", upper.extent)
	var river := MeshInstance3D.new()
	river.mesh = surface
	river.material_override = water
	river.position.y = WATER_Y
	art.add_child(river)
	_banks()
	art.batch_details(2.0)
	_lashings(upper)
	_lashings(lower)
	for station in $"../Stations".get_children():
		var top := station.get_node_or_null("Visual/Honey") as MeshInstance3D
		if top:
			top.material_override = art.paint("704428")
	var safety := Art.new()
	$"../Stations/FryWest1".add_child(safety)
	safety.prop(EXTINGUISHER, Vector3(-0.32, 1.24, -0.32), 0.79, 0.45)
	$"../..".flight.splashed.connect(_splash)


func seek(seconds: float) -> void:
	super.seek(seconds)
	water.set_shader_parameter("clock", seconds)
	water.set_shader_parameter("upper", Vector2(upper.position.x, upper.position.z))
	water.set_shader_parameter("lower", Vector2(lower.position.x, lower.position.z))
	if bridge.visible:
		# Solo practice keeps a continuous crossing throughout the drift.
		bridge.extent.y = lower.position.z - lower.extent.y + 0.01
		bridge.art.scale.z = bridge.extent.y / (bridge.tiles.y * Deck.PITCH * 0.5)
		var collider := bridge.get_node("Floor").get_child(0) as CollisionShape3D
		collider.shape.size.z = bridge.extent.y * 2


# Advice only: a ground throw is checked at impact, not at launch. The
# opposite drift direction makes today's visible deck a misleading target.
func landing_risk(point: Vector3, station: StringName) -> bool:
	if station != &"":
		return false # a real accepted moving station tracks its anchor
	for dt in [Pass.TIME - 1.0/60.0, Pass.TIME]:
		var future: float = clock + dt
		var at := Vector2(point.x,point.z)
		var on_deck := false
		for deck in [upper,lower]:
			var pos: Vector3 = deck.home + deck.offset(future)
			if Rect2(Vector2(pos.x,pos.z)-deck.extent,deck.extent*2).has_point(at):
				on_deck=true
		if bridge.visible:
			var lower_pos := lower.home + lower.offset(future)
			var extent := Vector2(bridge.extent.x,lower_pos.z-lower.extent.y+.01)
			if Rect2(Vector2(bridge.position.x,bridge.position.z)-extent,extent*2).has_point(at):
				on_deck=true
		if not on_deck:return true
	return false


func _splash(at: Vector3) -> void:
	var effects = $"../..".effects
	effects._burst(Vector3(at.x, WATER_Y, at.z), Color("#c3fff6"), 12, 0.085, 2.5, 10.0)
	effects.sound.emit(&"fall")


func _lashings(deck: Deck) -> void:
	var trim := deck.art
	var edge := deck.extent
	for side in [-1, 1]:
		var z: float = side * (edge.y - 0.06)
		trim.beam(Vector3(-edge.x, 0.12, z), Vector3(edge.x, 0.12, z), 0.076, "ffdf8e")
		for i in range(-1, 2):
			var at := Vector3(i * 2.56, 0, z)
			trim.orb(at, Vector3(0.42, 0.61, 0.42), "95632e")
			trim.orb(at + Vector3.UP * 0.28, Vector3(0.32, 0.08, 0.32), "ffe09a")
			for y in [0.12, 0.2]:
				trim.ring(at + Vector3.UP * y, 0.19, 0.043, "efc276")
		for j in 3:
			var along := (j - 1) * 1.97
			trim.ring(Vector3(side * (edge.x - 0.08), -0.02, along), 0.15, 0.055, "eabe69").rotation.x = PI / 2
	for i in range(-9, 10, 3):
		var band := Vector3(i * Deck.PITCH / 3, -0.16, 1.28 * sin(3.7 * i + deck.position.z))
		for dz in [-0.055, 0.055]:
			trim.ring(band + Vector3.BACK * dz, 0.209, 0.045, "f9d28a").rotation.x = PI / 2
	trim.batch_details(2.0)


func _banks() -> void:
	for i in range(-10, 11):
		var at := Vector3(i * 1.86, -0.36, -11.3 + 0.72 * sin(i * 1.94))
		art.prop(ROCK, at, 2.6, i * 1.72)
		art.prop(BUSH, at + Vector3.UP * 0.74, 2.85, i * 0.91)
		if i % 3 == 0:
			art.prop(PALM, at + Vector3.UP * 1.68, 4.7, i * 2.2)
		if i % 2 == 0:
			_lilies(at + Vector3.BACK * 1.87, i)
	for side in [-1, 1]:
		for i in 4:
			var at := Vector3(side * (8.5 + i * 1.75), 0.14, 8.35 + 0.48 * sin(i * 2.7))
			art.prop(ROCK, at + Vector3.DOWN * 0.48, 2.1, float(i))
			art.prop(BUSH, at + Vector3.UP * 0.31, 2.45, i * 2.1)


func _lilies(at: Vector3, index: int) -> void:
	at.y = WATER_Y + 0.038
	for i in 4:
		var p := at + Vector3(0.78 * cos(i * 1.65 + index), i * 0.009, 0.56 * sin(i * 1.65 + index))
		art.orb(p, Vector3(1.07, 0.065, 0.83), "7fbc32" if i % 2 else "4a902e")
		if i == 2:
			for petal in 5:
				var offset := Vector3(0.13, 0.09, 0).rotated(Vector3.UP, petal * TAU / 5)
				art.orb(p + offset, Vector3(0.17, 0.26, 0.17), "ffa6cc")
			art.orb(p + Vector3.UP * 0.19, Vector3.ONE * 0.14, "ffde61")
