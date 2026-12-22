extends Node3D

const Piece := preload("res://kitchen/world/motion_piece.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
var decks: Array[Piece] = []
var currents: Array[Piece] = []
var pieces: Array[Piece] = []
var clock := 0.0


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


func reset(duo: bool) -> void:
	for deck in decks:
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
	for deck in decks:
		if deck.visible and deck.area().has_point(at):
			return deck
	return null


func flow(at: Vector3) -> Vector3:
	for current in currents:
		if not current.area().has_point(Vector2(at.x, at.z)):
			continue
		if current.mode == Piece.Mode.BELT:
			return Vector3.RIGHT * current.belt_speed
		if current.active_fire:
			var away := (at-current.position).slide(Vector3.UP)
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
