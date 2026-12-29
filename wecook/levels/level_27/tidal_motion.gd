extends "res://kitchen/world/room_motion.gd"
## The tide follows the existing authoritative round clock; ordinary slots are synchronized.
const TIDE_PERIOD := 45.0
const CATCH_MARGIN := .45
const State := preload("res://kitchen/rules/kitchen_state.gd")
var catch_sites := {}
var pickups: Array[Node3D] = []
var decorative_floats: Array[Node3D] = []
@onready var sand: MeshInstance3D = $"../Sand"
@onready var water: MeshInstance3D = $"../Water"
@onready var terrain: Piece = $Terrain
func tidal_fraction(seconds: float) -> float:
	return .5-.5*cos(TAU*seconds/TIDE_PERIOD)
func shoreline_x(z: float, seconds: float) -> float:
	return lerpf(9.3,4.2,tidal_fraction(seconds))+.52*sin(z*.78)+.2*cos(z*1.8)
func bind(stations: Dictionary) -> void:
	var state: State = get_parent().get_parent().state
	var noise := FastNoiseLite.new()
	noise.frequency = .056
	noise.seed = 371
	var waves := noise.get_seamless_image(128,128)
	waves.generate_mipmaps()
	water.material_override = water.material_override.duplicate()
	sand.material_override = sand.material_override.duplicate()
	water.material_override.set_shader_parameter("waves",ImageTexture.create_from_image(waves))
	for station in stations.values():
		if station.has_method("set_submerged"):
			pickups.append(station)
			catch_sites[state.slots[station.station_id]] = Vector2(station.position.x,station.position.z)
	decorative_floats.clear()
	for child in $"../Scenery".get_children():
		if child is Node3D and child.has_method("seek"):
			decorative_floats.append(child)
	state.catch_refill_step = _catch_refill_step
	super.bind(stations)
func support(point: Vector3) -> Piece:
	if point.x < -9.3 or absf(point.z) > 4.65 or point.x > shoreline_x(point.z,clock):
		return null
	return terrain
func carry(cook: CharacterBody3D,_before: Vector3,delta: float,_can_fall := false) -> bool:
	var p := cook.position
	p.z = clampf(p.z,-4.35,4.35)
	p.x = clampf(p.x,-9.0,shoreline_x(p.z,clock+delta)-.35)
	p.y = .001
	cook.position = p
	cook.velocity.y = 0.0
	return false
func seek(seconds: float) -> void:
	super.seek(seconds)
	for decoration in decorative_floats:
		decoration.seek(seconds)
	for surface in [sand,water]:
		surface.material_override.set_shader_parameter("tide",tidal_fraction(seconds))
	for station in pickups:
		station.set_submerged(station.position.x > shoreline_x(station.position.z,seconds)-CATCH_MARGIN)
# Calculate wet-time windows from the same analytic shoreline as the art.
# The shared CATCH rule still owns the timer/refill; this supplies wet time only.
# Works with accelerated steps as well as the ordinary fixed simulation cadence.
func _catch_refill_step(slot: State.Slot, before: float, after: float) -> float:
	if not catch_sites.has(slot):
		return after-before
	var point: Vector2 = catch_sites[slot]
	var threshold := (shoreline_x(point.y,0.0)-CATCH_MARGIN-point.x)/5.1
	if threshold >= 1.0:
		slot.timer = 0.0
		return 0.0
	var wet_begin := acos(clampf(1.0-2.0*threshold,-1.0,1.0))*TIDE_PERIOD/TAU
	var wet_end := TIDE_PERIOD-wet_begin
	var partial := 0.0
	for cycle in range(floori(before/TIDE_PERIOD),floori(after/TIDE_PERIOD)+1):
		var start := cycle*TIDE_PERIOD+wet_begin
		var end := cycle*TIDE_PERIOD+wet_end
		var overlap := maxf(0.0,minf(after,end)-maxf(before,start))
		var previous := slot.timer if before>=start and before<end else 0.0
		if previous+overlap >= State.CATCH_RESPAWN:
			slot.timer = 0.0
			return State.CATCH_RESPAWN
		if after>=start and after<end:
			partial = previous+overlap
	slot.timer = 0.0
	return partial

func advance(food: Pass,seconds: float,free: Callable,replica := false) -> void:
	super.advance(food,seconds,free,replica)
	if replica:
		return
	# Raw food already on the exposed sand cannot stay collectible underwater.
	# Hosts remove it; replicas consume the existing authoritative parcel list.
	var flight = get_parent().get_parent().flight
	for id in food.parcels.keys():
		var parcel: Pass.Parcel = food.parcels[id]
		if parcel.age >= Pass.TIME and not parcel.cookware() and support(parcel.target) == null:
			food.parcels.erase(id)
			flight.splashed.emit(parcel.target)
