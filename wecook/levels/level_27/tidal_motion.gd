extends "res://kitchen/world/room_motion.gd"
## The tide follows the existing authoritative round clock; ordinary slots are synchronized.
const TIDE_PERIOD := 45.0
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
	for station in stations.values():
		if station.has_method("set_submerged"):
			pickups.append(station)
	decorative_floats.clear()
	for child in $"../Scenery".get_children():
		if child is Node3D and child.has_method("is_water_float"):
			decorative_floats.append(child)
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
		station.set_submerged(station.position.x > shoreline_x(station.position.z,seconds)-.30)
func advance(food: Pass,seconds: float,free: Callable,replica := false) -> void:
	super.advance(food,seconds,free,replica)
	if replica:
		return
	var state = get_parent().get_parent().state
	if state == null:
		return
	# Dry, depleted pickup slots wait for the next submergence; the existing
	# CATCH three-second timer refills them while underwater. No new wire state.
	for station in pickups:
		var slot = state.slots.get(station.station_id)
		if slot != null and not station.submerged and slot.item == 0:
			slot.timer = 0.0
