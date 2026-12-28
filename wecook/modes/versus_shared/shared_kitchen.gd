extends "res://kitchen/world/kitchen.gd"

const DuelState := preload("shared_state.gd")
const OwnFlight := preload("shared_flight.gd")
var markers: Array[Label3D] = []
var obstacles: Array[StaticBody3D] = []


func _init() -> void:
	flight.free()
	flight = OwnFlight.new()


func _ready() -> void:
	obstacles = [$World/ObstacleWest,$World/ObstacleEast]
	for id in DuelState.SWITCHES:
		var label := Label3D.new()
		label.position.y = 1.28
		label.rotation_degrees.x = -35
		label.pixel_size = .005
		label.font_size = 32
		label.outline_size = 9
		$World/Stations.get_node("WestSwitch" if id == &"a_switch" else "EastSwitch").add_child(label)
		markers.append(label)
	super._ready()
	# Keep the same kitchen entry, scene fixtures, flight and controls. Only
	# the order ledger and station permissions are duel-specific.
	state = DuelState.new(level_rules)
	for station in stations.values():
		state.register_station(station.station_id,station.kind,station.crate_item)
	state.reset(actor_ids)
	refresh_world()


func duel_state() -> DuelState:
	return state as DuelState


func obstacle_at(point: Vector3) -> bool:
	var s := duel_state()
	if s == null:
		return false
	for team in [1,2]:
		if s.blocked(team):
			var offset := obstacles[team-1].position-point
			if absf(offset.x)<.85 and absf(offset.z)<.85:
				return true
	return false


func try_interact_result(actor_id: int, station_id: StringName) -> UseResult:
	if station_id in DuelState.SWITCHES and actor_id != DuelState.team_of(station_id) and actor_id in actor_ids:
		var team := DuelState.team_of(station_id)
		var target := obstacles[team-1].position
		if _can_reach(cooks[actor_id],station_id) and duel_state()._switch_allowed(actor_id,station_id):
			for cook in cooks.values():
				if cook.position.slide(Vector3.UP).distance_to(target.slide(Vector3.UP)) < 1.1:
					state._announce(actor_id,"A player is in the obstacle area")
					return UseResult.REJECTED
			for parcel in flight.food.parcels.values():
				if parcel.target.distance_to(target) < 1.1:
					state._announce(actor_id,"Clear the obstacle area first")
					return UseResult.REJECTED
	return super.try_interact_result(actor_id,station_id)


func refresh_world() -> void:
	super.refresh_world()
	var s := duel_state()
	if s == null or markers.size()!=2:
		return
	for team in [1,2]:
		var active := s.blocked(team) and s.phase == State.Phase.RUNNING
		var obstacle := obstacles[team-1]
		obstacle.visible = active
		if obstacle.collision_layer != int(active):
			obstacle.collision_layer = int(active)
		var timer: float = s.slots[DuelState.SWITCHES[team-1]].timer
		var label := markers[team-1]
		label.text = ("%ds" % ceili(timer-DuelState.COOLDOWN+DuelState.ACTIVE_FOR)) if active else ("%ds" % ceili(timer) if timer>0.01 else "!")
		label.modulate = Color("#ec634a") if active else Color("#f1c865") if timer>0.01 else Color("#a5ffcb")
