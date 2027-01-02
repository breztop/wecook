extends "res://kitchen/world/room_motion.gd"

const Timeline := preload("res://levels/level_06/storm_state.gd")
const PITCH := 1.18
# Positions in the street are measured from the burner in the broken basket.
const RELOCATED := {
	&"hatch": Vector2(1, -6), &"hatch_2": Vector2(2, -6), &"returns": Vector2(3, -6),
	&"plates": Vector2(1, -3), &"work": Vector2(-1, -3),
	&"prep": Vector2(-1, -2), &"work_2": Vector2(-1, -1), &"prep_2": Vector2(-1, 0),
}
var city := {}
var cabin := {}
var salad := {}
var landed := false
var initialized := false
@onready var kitchen := $"../.."
@onready var basket: Deck = $StormDeck
@onready var square: Deck = $Square
@onready var arcade: Deck = $Arcade
@onready var sparks := [$Spark0, $Spark1, $Spark2, $Spark3]


func bind(stations: Dictionary) -> void:
	for id in stations:
		var station: Node3D = stations[id]
		if station.is_in_group("street_fixture") or id == &"street_drain":
			city[station] = station.position
		elif id in Timeline.SALAD_CRATES:
			salad[station] = station.position
		elif id in RELOCATED:
			cabin[station] = station.position
	$Scenery.build(stations)
	super.bind(stations)


func support(point: Vector3) -> Piece:
	if maxf(absf(point.x), absf(point.z)) < PITCH * 0.5:
		return null
	var at := Vector2(point.x, point.z)
	if not landed:
		return basket if basket.area().has_point(at) else null
	if square.area().has_point(at):
		return square
	if arcade.area().has_point(at):
		return arcade
	# Both authored ground pieces share the same edge at z=-2.95.
	# Rect2 half-open boundaries and floating-point rounding can leave
	# an infinitesimal unsupported seam that blocks a grounded cook.
	var lower:=square.area()
	var upper:=arcade.area()
	if absf(lower.position.y-upper.end.y)<.0002 and absf(at.y-lower.position.y)<.0002:
		if at.x>=maxf(lower.position.x,upper.position.x) and at.x<minf(lower.end.x,upper.end.x):
			return square
	return null


func seek(seconds: float) -> void:
	var before := clock
	super.seek(seconds)
	var on_street := seconds >= Timeline.LANDED
	var rewound := before >= Timeline.DESCENT and seconds < Timeline.DESCENT
	if not initialized or landed != on_street or rewound:
		landed = on_street
		_switch_kitchen()
		initialized = true
	for spark in sparks:
		spark.visible = seconds < Timeline.DESCENT
		if not spark.visible:
			spark.active_fire = false
	if not landed and seconds >= Timeline.DESCENT:
		# The camera travels with the basket, keeping food, feet and controls in
		# one coordinate system while the rooftops rise to meet the cooks.
		var progress := (seconds - Timeline.DESCENT) / (Timeline.LANDED - Timeline.DESCENT)
		var drop := -0.38 - 38.0 * (1.0 - smoothstep(0.12, 0.95, progress))
		var impact := exp(-5.0 * absf(seconds - (Timeline.LANDED - 0.55)))
		for deck in [square, arcade]:
			deck.visible = true
			deck.art.position.y = drop
		$Scenery.descend(progress, drop, impact, seconds)
		kitchen.frame_landing(smoothstep(0.12, 0.97, progress), impact, seconds)
		if before < Timeline.LANDED - 0.55 and seconds >= Timeline.LANDED - 0.55:
			kitchen.effects.sound.emit(&"hit")
	$Scenery.animate(seconds, landed)


func _switch_kitchen() -> void:
	basket.visible = not landed
	basket.get_node("Floor").collision_layer = int(not landed)
	for deck in [square, arcade]:
		deck.art.position.y = 0
	for station in salad:
		station.visible = not landed
		station.collision_layer = int(not landed)
		station.position = salad[station] + Vector3.LEFT * 60 if landed else salad[station]
	for station in city:
		station.visible = landed
		station.collision_layer = int(landed)
		# Targeting and throws use horizontal distances even for hidden meshes.
		station.position = city[station] if landed else city[station] + Vector3.RIGHT * 60
	for station in cabin:
		var cell: Vector2 = RELOCATED[station.station_id]
		station.position = Vector3(cell.x, 0, cell.y) * PITCH if landed else cabin[station]
	kitchen.flight.edge = Vector3(10.89, 0, 7.35) if landed else Vector3(4.99, 0, 4.99)
	$Scenery.set_ground(landed)
	kitchen.frame_landing(float(landed), 0.0, clock)
	if landed:
		_clear_impact()


func _clear_impact() -> void:
	# A displaced board can land on a player or a loose ingredient.
	for actor in kitchen.actor_ids:
		var cook: CharacterBody3D = kitchen.cooks[actor]
		for station in kitchen.stations.values():
			if station.horizontal_offset(cook.position).length() < 0.32:
				cook.position = kitchen.flight._floor(cook.position)
				cook.velocity = Vector3.ZERO
				break
	for parcel in kitchen.flight.food.parcels.values():
		if parcel.age >= Pass.TIME and not kitchen.flight._clear(parcel.target, parcel):
			parcel.target = kitchen.flight._floor(parcel.target)
