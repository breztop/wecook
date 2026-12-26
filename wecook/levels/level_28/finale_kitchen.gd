extends "res://kitchen/world/kitchen.gd"
const FinaleState := preload("res://levels/level_28/finale_state.gd")

func _ready() -> void:
	super._ready()
	if level_rules == null or not level_rules.validation_error().is_empty():
		return
	# Mirror the local state substitution used by level 06, retaining
	# all regular kitchen controls, host snapshots, stations and movement.
	state = FinaleState.new(level_rules)
	for station in stations.values():
		state.register_station(station.station_id, station.kind, station.crate_item)
	state.reset(actor_ids)
	refresh_world()

func frame_tide(progress: float) -> void:
	_overview.x = lerpf(-7.08, 7.08, progress)
	if not follow_actor or zoom_index >= VIEWS.size():
		_fit_view()
