extends "res://kitchen/world/room_motion.gd"
const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")
const WARN_AT := 175.0
const TRANSFER_START := 178.0
const MENU_AT := 180.0
const TRANSFER_END := 182.0
var left_decks: Array[Deck] = []
var right_decks: Array[Deck] = []
var left_fixtures := {}
var right_fixtures := {}
var _rendered_stage := -1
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
	# Batch only the rigid scenery regions independently. Animated boats,
	# floating buoys and fish have scripts and remain separate by design.
	StaticBatch.batch_region($FinaleHarbour,6.0,3,true)
	StaticBatch.batch_region(left_art,5.0,2,true)
	StaticBatch.batch_region(right_art,5.0,2,true)
	super.bind(stations)

# Whole outgoing deck closes at its authored tide transition.
func seconds_until_close(_point: Vector3, seconds: float) -> float:
	return maxf(0.0, TRANSFER_START - seconds)

func is_transitioning() -> bool:
	return clock >= TRANSFER_START and clock < TRANSFER_END

func is_left(point: Vector3) -> bool:
	for deck in left_decks:
		if deck.area().has_point(Vector2(point.x,point.z)):
			return true
	return false

func support(point: Vector3) -> Piece:
	var deck := super.support(point)
	if deck and _active_deck(deck):
		return deck
	# The authored bridge edges share coordinates, but independently computed
	# float bounds can leave an infinitesimal unsupported seam. Only expand
	# visible, active deck footprints; submerged islands stay non-walkable.
	var at := Vector2(point.x,point.z)
	for candidate in decks:
		if _active_deck(candidate) and candidate.area().grow(.0001).has_point(at):
			return candidate
	return null

func _active_deck(deck: Piece) -> bool:
	return deck.visible and not (deck in left_decks and clock >= TRANSFER_END) and not (deck in right_decks and clock < TRANSFER_END)

func height(point: Vector3) -> float:
	# Visual elevation only: left cooks travel down with the sinking platform
	# before the authoritative transfer. Snapshot/player positions stay planar.
	if is_transitioning():
		if is_left(point):
			return -2.5*smoothstep(TRANSFER_START,TRANSFER_END,clock)
		for deck in right_decks:
			if deck.area().has_point(Vector2(point.x,point.z)):
				return -2.5*(1.0-smoothstep(TRANSFER_START,TRANSFER_END,clock))
	return super.height(point)

func seek(seconds: float) -> void:
	super.seek(seconds)
	var changing := is_transitioning()
	var stage := 1 if changing else (2 if seconds >= TRANSFER_END else 0)
	warning_lights.visible = seconds >= WARN_AT and seconds < TRANSFER_START and fmod(seconds,0.5)<0.25
	# Static phases do not need per-frame writes for dozens of fixtures or
	# repeated overview fitting. Only the four-second animation interpolates.
	if stage == _rendered_stage and not changing:
		return
	_rendered_stage = stage
	var progress := smoothstep(TRANSFER_START,TRANSFER_END,seconds)
	var outgoing := seconds < TRANSFER_END
	var incoming := seconds >= TRANSFER_START
	var left_y := -2.5*progress
	var right_y := -2.5*(1.0-progress)
	for station in left_fixtures:
		_set_fixture(station,left_fixtures[station],outgoing,not changing,left_y,-90.0)
	for station in right_fixtures:
		_set_fixture(station,right_fixtures[station],incoming,seconds>=TRANSFER_END,right_y,90.0)
	for deck in left_decks:
		deck.visible = outgoing
		deck.get_node("Floor").collision_layer = int(outgoing and not changing)
		deck.art.position.y = left_y
		deck.ropes.position.y = left_y
		if deck.has_method("tide"):
			deck.tide(progress)
	for deck in right_decks:
		deck.visible = incoming
		deck.get_node("Floor").collision_layer = int(seconds>=TRANSFER_END)
		deck.art.position.y = right_y
		deck.ropes.position.y = right_y
	left_art.visible = outgoing
	left_art.position.y = left_y
	right_art.visible = incoming
	right_art.position.y = right_y
	if kitchen.has_method("frame_tide"):
		kitchen.frame_tide(progress)

func _set_fixture(station: Node3D, at: Vector3, visible_now: bool, active: bool, y: float, hidden_x: float) -> void:
	station.position = at+Vector3(0,y,0) if visible_now else at+Vector3(hidden_x,0,0)
	if station.has_method("set_submerged"):
		station.set_submerged(not visible_now)
	else:
		station.visible = visible_now
		station.collision_layer = int(active)

func _safe_right(from: Vector3, index: int) -> Vector3:
	# Free central walking band between the northern/southern tank rows.
	return Vector3(11.8+float(index)*3.54,.001,-7.08 if from.z<0 else 7.08)

func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	var before := clock
	super.advance(food,seconds,free,replica)
	if replica:
		return
	if before < MENU_AT and seconds >= MENU_AT:
		_transfer_players()
	if not (before < TRANSFER_END and seconds >= TRANSFER_END):
		return
	_transfer_food(food)

func _transfer_players() -> void:
	# Host only. Transfer left-side players once, with all hands/score intact.
	# Existing movement synchronizer listens to respawned to reset its predictor;
	# no FALL/RESPAWN cue or recovery timer is emitted.
	for actor in kitchen.actor_ids:
		var cook = kitchen.cooks[actor]
		if kitchen.fallen(actor) or not is_left(cook.position):
			continue
		var old: Vector3 = cook.position
		cook.position = _safe_right(old,actor-1)
		cook.velocity = Vector3.ZERO
		cook.dash_left = 0
		cook.compensate_platform(cook.position-old)
		kitchen.focused[actor] = &""
		kitchen.respawned.emit(actor)

func _transfer_food(food: Pass) -> void:
	# Preserve food from the temporary work dock: four matching empty right tables.
	for i in range(1,5):
		var old_id := StringName("docktransfer%d"%i)
		var new_id := StringName("pooltransfer%d"%i)
		var old_slot = kitchen.state.slots[old_id]
		var new_slot = kitchen.state.slots[new_id]
		new_slot.item = old_slot.item
		new_slot.stack = old_slot.stack
		new_slot.timer = old_slot.timer
		new_slot.working = old_slot.working
		old_slot.item = kitchen.State.Item.EMPTY
		old_slot.stack = 0
		old_slot.timer = 0.0
		old_slot.working = false
	for parcel in food.parcels.values():
		if parcel.age >= Pass.TIME and is_left(parcel.target):
			var at := _safe_right(parcel.target,0)
			parcel.target = kitchen.flight._floor(at)
