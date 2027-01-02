extends Node3D

const Deck := preload("res://kitchen/world/campaign_deck.gd")
const Device := preload("res://kitchen/world/stage_device.gd")
const Piece := preload("res://kitchen/world/motion_piece.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
var decks: Array[Piece] = []
var currents: Array[Piece] = []
var pieces: Array[Piece] = []
@export var portals := PackedVector3Array()
@export var water_gaps := false
# This authored open-air kitchen warns of unsupported food landings.
@export var warn_open_air_landing := false
# Static-water scenes can opt into the same preview with the water warning.
@export var warn_water_landing := false
# Only authored, touching deck seams may opt into this floating-point tolerance.
@export var deck_seam_tolerance := 0.0
var clock := 0.0


# Scene-authored wash units consist of two logical stations. Reparenting
# makes targeting independent, but the drain must follow the basin rider.
# Append only when missing; legacy scenes already listing both stay intact.
func attach_station_pair(primary: StringName, companion: StringName) -> void:
	for part in get_children():
		if part is Piece and part.mode == Piece.Mode.DECK and part.riders.has(primary):
			if not part.riders.has(companion):
				part.riders = part.riders.duplicate()
				part.riders.append(companion)


func bind(stations: Dictionary) -> void:
	for node in get_children():
		if node is Piece:
			node.bind(stations)
			pieces.append(node)
			if node.mode == Piece.Mode.DECK:
				decks.append(node)
			elif node.mode in [Piece.Mode.BELT, Piece.Mode.FIRE]:
				currents.append(node)
	reset(true)
	for station in stations.values():
		var deck := support(station.position)
		if deck is Deck and deck.rise>0:
			station.position.y = deck.height_at(station.position)


func height(point: Vector3) -> float:
	var deck := support(point)
	return deck.height_at(point) if deck is Deck else 0.0


func reset(duo: bool) -> void:
	for deck in decks:
		if deck is Deck and is_instance_valid(deck.signal_mesh):
			deck.signal_mesh.visible = duo
		if deck.solo_only:
			deck.visible = not duo
			deck.get_node("Floor").collision_layer = 0 if duo else 1
	seek(0.0)


func seek(seconds: float) -> void:
	clock = seconds
	for part in pieces:
		part.seek(seconds)


func support(point: Vector3) -> Piece:
	var at := Vector2(point.x, point.z)
	for part in pieces:
		if part is Device and part.device==2 and part.area().has_point(at):
			return null
	for deck in decks:
		if deck.visible and deck.area().has_point(at):
			return deck
	if deck_seam_tolerance > 0.0:
		for deck in decks:
			if deck.visible and deck.area().grow(deck_seam_tolerance).has_point(at):
				return deck
	return null


func flow(at: Vector3) -> Vector3:
	for current in currents:
		if not current.area().has_point(Vector2(at.x, at.z)):
			continue
		if current.mode == Piece.Mode.BELT:
			return (Vector3.BACK if current.vertical else Vector3.RIGHT) * current.belt_speed
		if current.active_fire:
			var center := current.area().get_center()
			var away := (at-Vector3(center.x,0,center.y)).slide(Vector3.UP)
			return (away.normalized() if away.length_squared() > 0.001 else Vector3.RIGHT)*6.2
	return Vector3.ZERO


# Movement is evaluated inside player simulation so the network's predicted
# position includes the same displacement as the host's authoritative body.
func carry(cook: CharacterBody3D, before: Vector3, delta: float, can_fall := false) -> bool:
	var deck := support(before)
	if deck == null:
		return can_fall
	var at := cook.position
	var next := support(at)
	if next == null:
		if can_fall:
			return true
		# Clamp only the unsupported axis. A player can walk along a ledge
		# or step straight across when the lift is docked.
		var room := deck.area().grow(-0.015)
		var clipped := Vector2(at.x,at.z).clamp(room.position,room.end)
		at.x = clipped.x
		at.z = clipped.y
		next = deck
	# Rebuild from the deck frame, without integrating gravity on a flat floor.
	var local := at - next.position
	at = next.home + next.offset(clock + delta) + local
	at.y = 0.001
	cook.velocity.y = 0
	for i in portal_count():
		var gate := portals[i]
		if at.distance_to(gate) < 0.58 and before.distance_to(gate) >= 0.58 and portal_entry_allowed(cook,i):
			at = portal_arrival(cook,i,before,at)
			break
	cook.position = at
	return false


func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	var dt := seconds-clock
	for parcel in food.parcels.values():
		if parcel.age < Pass.TIME:
			continue
		var deck := support(parcel.target)
		if deck == null:
			continue
		var drift: Vector3 = parcel.target + flow(parcel.target) * dt
		if not replica and drift != parcel.target and support(drift) != null and free.call(drift,parcel):
			parcel.target = drift
		parcel.target = deck.home + deck.offset(seconds) + (parcel.target - deck.position)
	seek(seconds)


# Optional authored presentation hint. Never participates in authority or collision.
func landing_risk(point: Vector3, station: StringName) -> bool:
	return (warn_open_air_landing or warn_water_landing) and water_gaps and station == &"" and support(point) == null


func landing_warning() -> String:
	return tr("May fall into clouds") if warn_open_air_landing else tr("May land in water")


func throw_distance(_start: Vector3, _direction: Vector3, distance: float) -> float:
	return distance


func portal_count() -> int:
	return portals.size()


# The default portal semantics are unchanged. Authored portal encounters
# may reserve a collision-safe arrival without changing any network fields.
func portal_entry_allowed(_cook: CharacterBody3D,_index:int) -> bool:
	return true


func portal_arrival(_cook: CharacterBody3D,index:int,_before:Vector3,_at:Vector3) -> Vector3:
	return portals[index ^ 1]
