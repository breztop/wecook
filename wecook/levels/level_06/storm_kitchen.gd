extends "res://kitchen/world/kitchen.gd"

const Pass := preload("res://kitchen/rules/food_pass.gd")
const StormState := preload("res://levels/level_06/storm_state.gd")


func _ready() -> void:
	super._ready()
	# Use the final station list after the kitchen has detached both drain trays.
	var storm := StormState.new(level_rules)
	storm.belt_changed.connect(flight.landed.emit)
	storm.cookware_exited.connect(_drop_cookware)
	state = storm
	for station in stations.values():
		state.register_station(station.station_id, station.kind, station.crate_item)
	_bind_sink_pairs()
	state.reset(actor_ids)
	refresh_world()


# Only the authoritative kitchen advances the belt. Replicas receive the
# chosen floor position in the same snapshot as the emptied last cell.
func _drop_cookware(item: State.Item, heat: float) -> void:
	var cells: Array[Vector3] = []
	for x in range(-5, 9):
		for z in range(-5, 5):
			cells.append(Vector3(x, 0, z) * 1.18)
	cells.shuffle()
	for at in cells:
		if not flight._clear(at):
			continue
		var occupied := false
		for actor in actor_ids:
			if cooks[actor].position.distance_to(at) < 0.9:
				occupied = true
		if occupied:
			continue
		var food := flight.food
		var parcel := Pass.Parcel.new()
		parcel.item = item
		parcel.heat = heat
		parcel.owner = 1
		parcel.age = Pass.TIME
		parcel.origin = at
		parcel.target = at
		food.serial += 1
		food.parcels[food.serial] = parcel
		return


func frame_landing(progress: float, impact: float, seconds: float) -> void:
	# The street extends farther to the east. Ease the overview toward its centre.
	_overview = Vector3(0, 18.065, 13.287).lerp(Vector3(1.77, 24.4, 17.37), progress)
	_overview_fov = lerpf(29.0, 30.5, progress)
	if not follow_actor or zoom_index >= FULL_VIEW:
		_fit_view()
		camera.position += Vector3(sin(seconds * 36), cos(seconds * 43), 0) * impact * 0.19
	camera.rotation.z = 0.028 * sin(seconds * 3.6) * sin(progress * PI) + 0.012 * impact * sin(seconds * 33)


# The ticket pause and switch to the street are real rule phases.
# Phase-specific messages take priority over the shared live recipe coach.
func phase_tip() -> String:
	var seconds:=state.elapsed
	if state.phase==State.Phase.FINISHED:return ""
	if seconds<8.0:return tr("Airborne · serve salads and wash plates")
	if seconds>=StormState.DESCENT and seconds<StormState.LANDED:
		return tr("Landing in %ds · orders paused")%ceili(StormState.LANDED-seconds)
	if seconds>=StormState.LANDED and seconds<142.0:
		return tr("Street sushi · take food from moving belts")
	if seconds>=110.0 and seconds<StormState.DESCENT and state.orders.size()<=2:
		return tr("Landing soon · finish salads")
	return ""
