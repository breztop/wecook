extends "res://kitchen/world/kitchen.gd"

const StormState := preload("res://levels/level_06/storm_state.gd")


func _ready() -> void:
	super._ready()
	# Use the final station list after the kitchen has detached both drain trays.
	state = StormState.new(level_rules)
	for station in stations.values():
		state.register_station(station.station_id, station.kind, station.crate_item)
	state.reset(actor_ids)
	refresh_world()


func frame_landing(progress: float, impact: float, seconds: float) -> void:
	# The street extends farther to the east. Ease the overview toward its centre.
	_overview = Vector3(0, 18.065, 13.287).lerp(Vector3(1.77, 24.4, 17.37), progress)
	_overview_fov = lerpf(29.0, 30.5, progress)
	if not follow_actor or zoom_index >= VIEWS.size():
		_fit_view()
		camera.position += Vector3(sin(seconds * 36), cos(seconds * 43), 0) * impact * 0.19
	camera.rotation.z = 0.028 * sin(seconds * 3.6) * sin(progress * PI) + 0.012 * impact * sin(seconds * 33)
