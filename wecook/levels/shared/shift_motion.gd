extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const INTERVAL := 1.35
# Ordered counter IDs. A blocked end backs up the line without dropping a dish.
@export var conveyors := PackedStringArray()
@export var refined_belts := false
@export var walls := PackedVector3Array()
@export var change_at := 0.0
var tracks: Array[PackedStringArray] = []
var gate_decks: Array[Piece] = []
var fires: Array[Device] = []
var trim := Art.new()
@onready var room := $"../.."
@onready var landscape := $Scenery
var stage_lights: Array[OmniLight3D] = []


func bind(stations: Dictionary) -> void:
	add_child(trim)
	for point in walls:
		var body := StaticBody3D.new()
		add_child(body)
		body.position = point + Vector3.UP * 0.53
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.18, 1.06, 1.18)
		body.add_child(shape)
		trim.box(body.position, shape.shape.size, "883c2a")
		trim.box(point + Vector3.UP * 1.06, Vector3(1.18, 0.11, 1.2), "bd4832")
	for child in get_children():
		if child is Device and child.device == 8:
			fires.append(child)
			_hearth(child)
	# At junctions, draw one arrow pointing down the outgoing belt.
	var directions := {}
	var outgoing := {}
	for line in conveyors:
		var keys := line.split(",")
		tracks.append(keys)
		for i in keys.size():
			var pos: Vector3 = stations[keys[i]].position
			if i + 1 < keys.size():
				directions[keys[i]] = stations[keys[i + 1]].position - pos
				outgoing[keys[i]] = true
			elif not directions.has(keys[i]):
				directions[keys[i]] = pos - stations[keys[i - 1]].position
	for key in directions:
		var station: Node3D = stations[key]
		var dir: Vector3 = directions[key]
		var cap := Art.new()
		station.add_child(cap)
		cap.rotation.y = atan2(-dir.z, dir.x)
		cap.box(Vector3.UP * 0.862, Vector3(1.16, 0.028, 1.12), "38494a" if refined_belts else "394063")
		for side in [-1, 1]:
			cap.box(Vector3(0, 0.882, side * 0.51), Vector3(1.14, 0.038, 0.055), "c2b49a" if refined_belts else "f6b248")
			if not refined_belts or outgoing.has(key):
				cap.box(Vector3(0, 0.889, side * 0.14), Vector3(0.46, 0.024, 0.064), "f7cc72" if refined_belts else "72eeff", not refined_belts).rotation.y = side * 0.74
		if refined_belts:
			for rib in [-0.42, -0.21, 0.0, 0.21, 0.42]:
				cap.box(Vector3(rib, 0.878, 0), Vector3(0.023, 0.012, 0.91), "607070")
			if not outgoing.has(key):
				# End of the line is a pickup table, not an arrow into water.
				cap.box(Vector3(0.46, 0.892, 0), Vector3(0.09, 0.046, 0.94), "f7cc72")
			cap.batch_details(0.0)
	_dress()
	super.bind(stations)
	for point in portals:
		gate_decks.append(support(point))


func _hearth(fire: Device) -> void:
	var body := StaticBody3D.new()
	fire.add_child(body)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(1.16, 0.84, 1.16)
	collision.position.y = 0.42
	body.add_child(collision)
	fire.art.box(Vector3.UP * 0.38, Vector3(1.16, 0.76, 1.16), "6c3632")
	for y in [0.12, 0.69]:
		fire.art.box(Vector3.UP * y, Vector3(1.17, 0.11, 1.17), "df9342")
	for side in [-1, 1]:
		for i in 4:
			fire.art.ring(Vector3(0.23 * side, 0.97 + 0.08 * i, 0), 0.18, 0.04, "bd6a2c")


func support(point: Vector3) -> Piece:
	for wall in walls:
		var offset := (point - wall).abs()
		if maxf(offset.x, offset.z) < 0.59:
			return null
	for fire in fires:
		var d := (point - fire.position).abs()
		if maxf(d.x, d.z) < 0.59:
			return null
	var floor_piece := super.support(point)
	if not floor_piece:
		for deck in decks:
			if deck.visible and deck.area().grow(0.0001).has_point(Vector2(point.x, point.z)):
				return deck
	return floor_piece


func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	if not replica and not tracks.is_empty():
		for tick in range(floori(clock / INTERVAL), floori(seconds / INTERVAL)):
			for keys in tracks:
				for i in range(keys.size() - 1, 0, -1):
					var src := StringName(keys[i - 1])
					var dst := StringName(keys[i])
					var state: State = room.state
					if state.slots[src].item != State.Item.EMPTY and state.slots[dst].item == State.Item.EMPTY:
						var old := state.slots[dst]
						state.slots[dst] = state.slots[src]
						state.slots[src] = old
						room.flight.landed.emit(src)
						room.flight.landed.emit(dst)
	super.advance(food, seconds, free, replica)


func _dress() -> void:
	var bounds: Vector2 = room.bounds
	if landscape.theme in [0, 5]:
		landscape.bank.hide()
		landscape.water.position.y = -0.82
		landscape.water.material_override = trim.paint("463735")
	if landscape.theme == 6 and not landscape.natural_water and has_node("Floor0") and $Floor0.get("paving") == "rift":
		landscape.water.material_override.set_shader_parameter("tint", Color("68db62"))
	var rear := -bounds.y - 1.75
	# Keep the decorative skyline clear of the outer row on larger maps.
	if landscape.theme in [3, 4, 7] and not landscape.architecture:
		landscape.bank.position.z = minf(0, rear + 6.5)
	if landscape.theme == 1 and not landscape.refined_sky:
		for child in landscape.sky.get_children():
			if child.has_node("Foreground"):
				child.get_node("Foreground").hide()
				child.get_node("Silhouette").position.z -= 7
	for side in [-1, 1]:
		var p := Vector3(side * (bounds.x + 1.68), 0, rear)
		match landscape.theme:
			1:
				if not landscape.refined_sky:
					trim.prop(preload("res://assets/map/LS_FG_BALLOON_CART.glb"), p, 3.4, side * 0.65)
			3, 7:
				trim.prop(preload("res://assets/map/LS_MN_HEADFRAME.glb"), p, 4.8)
				trim.prop(preload("res://assets/map/LS_MN_CART.glb"), p + Vector3.BACK * 4.6, 1.9)
			4:
				if not landscape.architecture:
					trim.prop(preload("res://assets/map/LS_CASTLE_TURRET.glb"), p, 4.6)
					for i in 4:
						var at := Vector3(side * (bounds.x + 0.7), 0.62, (i - 1.5) * bounds.y * 0.54)
						trim.orb(at, Vector3(0.32, 0.55, 0.32), "68f6fa", true)
						trim.ring(at, 0.26, 0.042, "ffcd76")
			5:
				trim.prop(preload("res://assets/map/LS_CS_SHOP_A.glb"), p, 4.6, side * 0.32)
			2, 6:
				trim.prop(preload("res://assets/map/LS_DL_BCH_PALM.glb"), p, 5.4, side * 0.64)
		if (landscape.theme == 4 and landscape.architecture and change_at <= 0) or landscape.refined_sky:
			continue
		stage_lights.append(trim.lamp(Vector3(side * bounds.x * 0.54, 2.3, rear + 1.2), "ffbe62", 5.3))


func seek(seconds: float) -> void:
	super.seek(seconds)
	for i in gate_decks.size():
		var gate := get_node("Portal%d" % i) as Device
		var deck := gate_decks[i]
		if not deck:
			continue
		gate.position = gate.home + deck.position - deck.home
		portals[i] = gate.position
	if change_at > 0 and landscape.theme == 4:
		var shifted := seconds >= change_at
		for lamp in stage_lights:
			lamp.light_color = Color("6bddff") if shifted else Color("ffb254")
			lamp.light_energy = 1.6 + maxf(0, 1 - absf(seconds - change_at)) * 6.0
