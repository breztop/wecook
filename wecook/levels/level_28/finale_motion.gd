extends "res://kitchen/world/room_motion.gd"
## Existing authoritative room clock drives all deterministic zone transitions.
const WARN_AT := 177.0
const FLOOD_AT := 180.0
const RISE_END := 183.0
var left_decks: Array[Deck] = []
var right_decks: Array[Deck] = []
var left_fixtures := {}
var right_fixtures := {}
var last_stage := -1
var initialized := false
@onready var kitchen = $"../.."
@onready var warning_lights: Node3D = $WarningLights
@onready var left_art: Node3D = $LeftScenery
@onready var right_art: Node3D = $RightScenery

func bind(stations: Dictionary) -> void:
	for node in get_children():
		if node is Deck:
			if node.is_in_group("finale_left_deck"):
				left_decks.append(node)
			elif node.is_in_group("finale_right_deck"):
				right_decks.append(node)
	for station in stations.values():
		if station.is_in_group("finale_left_fixture"):
			left_fixtures[station] = station.position
		elif station.is_in_group("finale_right_fixture"):
			right_fixtures[station] = station.position
	super.bind(stations)

func support(point: Vector3) -> Piece:
	var deck := super.support(point)
	if deck in left_decks and clock >= FLOOD_AT:
		return null
	if deck in right_decks and clock < RISE_END:
		return null
	return deck

func seek(seconds: float) -> void:
	super.seek(seconds)
	var stage := 0 if seconds < FLOOD_AT else (1 if seconds < RISE_END else 2)
	if not initialized or stage != last_stage:
		last_stage = stage
		initialized = true
		for station in left_fixtures:
			_set_fixture(station,left_fixtures[station],stage==0,-90.0)
		for station in right_fixtures:
			_set_fixture(station,right_fixtures[station],stage==2,90.0)
	for deck in left_decks:
		deck.visible = stage == 0
		deck.get_node("Floor").collision_layer = int(stage==0)
		deck.art.position.y = -0.35*smoothstep(WARN_AT,FLOOD_AT,seconds)
	for deck in right_decks:
		deck.visible = stage > 0
		deck.get_node("Floor").collision_layer = int(stage==2)
		deck.art.position.y = -2.3*(1.0-smoothstep(FLOOD_AT,RISE_END,seconds))
	left_art.visible = stage == 0
	left_art.position.y = -0.35*smoothstep(WARN_AT,FLOOD_AT,seconds)
	right_art.visible = stage > 0
	right_art.position.y = -2.3*(1.0-smoothstep(FLOOD_AT,RISE_END,seconds))
	warning_lights.visible = seconds >= WARN_AT and seconds < FLOOD_AT and fmod(seconds,0.5)<0.25
	if kitchen.has_method("frame_tide"):
		kitchen.frame_tide(smoothstep(WARN_AT,RISE_END,seconds))

func _set_fixture(station: Node3D, at: Vector3, active: bool, hidden_x: float) -> void:
	station.position = at if active else at+Vector3(hidden_x,0,0)
	if station.has_method("set_submerged"):
		station.set_submerged(not active)
	else:
		station.visible = active
		station.collision_layer = int(active)

func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	var before := clock
	super.advance(food,seconds,free,replica)
	if replica or not (before < FLOOD_AT and seconds >= FLOOD_AT):
		return
	# Do not wait for a movement input to register the loss of support.
	for actor in kitchen.actor_ids:
		if not kitchen.fallen(actor) and support(kitchen.cooks[actor].position)==null:
			kitchen.state.lose_food(actor)
			kitchen.set_recovery(actor,kitchen.state.rules.respawn_seconds)
			kitchen.mark(actor,kitchen.Cue.FALL)
	for serial in food.parcels.keys():
		var parcel = food.parcels[serial]
		if parcel.age>=Pass.TIME and support(parcel.target)==null:
			food.parcels.erase(serial)
