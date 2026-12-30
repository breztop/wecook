extends "res://kitchen/world/kitchen.gd"
const FinaleState := preload("res://levels/level_28/finale_state.gd")
const FinaleMotion := preload("res://levels/level_28/finale_motion.gd")
const FinaleFlight := preload("res://levels/level_28/finale_flight.gd")

func _init() -> void:
	flight.free()
	flight = FinaleFlight.new()

func _ready() -> void:
	super._ready()
	if level_rules == null or not level_rules.validation_error().is_empty():
		return
	state = FinaleState.new(level_rules)
	for station in stations.values():
		state.register_station(station.station_id, station.kind, station.crate_item)
	_bind_sink_pairs()
	state.reset(actor_ids)
	refresh_world()

func frame_tide(progress: float) -> void:
	_overview.x = lerpf(-7.08, 7.08, progress)
	if not follow_actor or zoom_index >= FULL_VIEW:
		_fit_view()

func drive_actor(actor_id: int, axis: Vector2, delta: float) -> void:
	if (motion as FinaleMotion).is_transitioning():
		cooks[actor_id].velocity = Vector3.ZERO
		cooks[actor_id].dash_left = 0
		return
	# During replica catch-up, don't walk an obsolete left-side coordinate.
	if flight.replica and motion.clock >= FinaleMotion.TRANSFER_END and (motion as FinaleMotion).is_left(cooks[actor_id].position):
		return
	super.drive_actor(actor_id,axis,delta)

func try_dash(actor: int, direction: Vector2) -> bool:
	return not (motion as FinaleMotion).is_transitioning() and super.try_dash(actor,direction)

func _can_reach(cook: Cook, station_id: StringName) -> bool:
	return not (motion as FinaleMotion).is_transitioning() and super._can_reach(cook,station_id)

func target_for(cook: Cook) -> StringName:
	return &"" if (motion as FinaleMotion).is_transitioning() else super.target_for(cook)

func advance_work(delta: float, holds: Dictionary[int,StringName]) -> void:
	if (motion as FinaleMotion).is_transitioning():
		holds.clear()
		_hold_targets.clear()
		flight.aiming = {1:false,2:false}
	super.advance_work(delta,holds)

func refresh_world() -> void:
	super.refresh_world()
	if motion and (motion as FinaleMotion).is_transitioning():
		# Avoid text floating over a submerged deck during the cinematic.
		for station in stations.values():
			if station.is_in_group("finale_left_fixture") or station.is_in_group("finale_right_fixture"):
				station.title.hide()
				station.status.hide()
				station.meter.hide()
				station.selection.hide()
