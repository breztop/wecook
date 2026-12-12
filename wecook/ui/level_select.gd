extends Control

## Drivable shift map: the truck roams the islands, the nearest marker raises its
## card, and E starts that shift solo. Card order still matches the registration
## order so the flow tests can address entries by index.

const CARD_SCENE := preload("res://ui/level_card.tscn")
const Marker := preload("res://ui/level_marker.gd")
const Truck := preload("res://ui/level_truck.gd")

signal start_requested(level_id: StringName, co_op: bool, practice: bool)
signal back_requested

const HEADER_HEIGHT := 96.0
const PANEL_HEIGHT := 226.0
const PANEL_GAP := 24.0

const LANE_HALF := 52.0
const ISLAND_RADIUS := 150.0
## Keeps the truck body off the waterline.
const HULL := 20.0
const REACH := 104.0
const SLACK := Vector2(430.0, 420.0)

const ACCEL := 1500.0
const BRAKE := 2150.0
const MAX_SPEED := 380.0

## Snake path through the islands. Extra registrations continue below the last stop.
const SLOTS := [
	Vector2(680.0, 420.0),
	Vector2(1020.0, 350.0),
	Vector2(1360.0, 400.0),
	Vector2(1660.0, 520.0),
	Vector2(1800.0, 760.0),
	Vector2(1500.0, 880.0),
	Vector2(1170.0, 820.0),
	Vector2(880.0, 900.0),
]

@onready var view: Control = %View
@onready var world: Node2D = %World
@onready var terrain: Node2D = %Terrain
@onready var cards_root: VBoxContainer = %Cards
@onready var focus_panel: Panel = %Focus
@onready var focus_hint: Label = %FocusHint
@onready var idle_hint: Label = %Idle
@onready var progress: Label = %Progress

## Every registration is shown, in order, including the invalid ones.
var cards: Array = []
var markers: Array = []
## Only usable registrations are addressable by ID (first one wins).
var selected_id: StringName
## Marker the truck is parked next to, if any.
var focused: Node2D
var truck: Node2D

var _by_id: Dictionary = {}
var _points: Array[Vector2] = []
var _world_size := Vector2(2680.0, 1500.0)
var _camera := Vector2.ZERO
var _camera_ready := false


func _ready() -> void:
	truck = Truck.new()
	world.add_child(truck)


## entries: Array of { id, title, goal_text, record_text, available, solo_score }.
func display(entries: Array, pick: StringName) -> void:
	_clear()
	for entry: Dictionary in entries:
		var card: Node = CARD_SCENE.instantiate()
		cards_root.add_child(card)
		card.display(entry)
		card.visible = false
		card.selected.connect(select)
		card.start_requested.connect(_forward_start)
		cards.append(card)
		if entry.get("available") and not _by_id.has(entry.get("id")):
			_by_id[entry.get("id")] = card

	_build_stops(entries)
	_place_truck(pick)
	_show_progress(entries)

	if _by_id.has(pick):
		select(pick)
	else:
		for entry: Dictionary in entries:
			if entry.get("available") and _by_id.has(entry.get("id")):
				select(entry.get("id"))
				break
	idle_hint.visible = true


func card_for(id: StringName) -> Node:
	return _by_id.get(id)


func select(id: StringName) -> void:
	if not _by_id.has(id):
		return
	selected_id = id
	var target: Node = _by_id[id]
	for card in cards:
		card.set_selected(card == target)


func show_empty(message: String) -> void:
	_clear()
	idle_hint.text = message
	idle_hint.visible = true
	progress.text = ""


func _process(delta: float) -> void:
	if truck == null:
		return
	_drive(delta)
	_track()
	_follow(delta)
	_enter()


func _drive(delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	input += Input.get_vector(&"move_left_p2", &"move_right_p2", &"move_forward_p2", &"move_back_p2")
	input = input.limit_length()

	if input.length() > 0.05:
		truck.velocity = truck.velocity.move_toward(input * MAX_SPEED, ACCEL * delta)
	else:
		truck.velocity = truck.velocity.move_toward(Vector2.ZERO, BRAKE * delta)
	if truck.velocity.length() < 4.0:
		truck.velocity = Vector2.ZERO

	var step: Vector2 = truck.velocity * delta
	var next: Vector2 = truck.position + step
	if _walkable(next):
		truck.position = next
	elif _walkable(Vector2(next.x, truck.position.y)):
		truck.position = Vector2(next.x, truck.position.y)
	elif _walkable(Vector2(truck.position.x, next.y)):
		truck.position = Vector2(truck.position.x, next.y)

	if truck.velocity.length() > 14.0:
		truck.facing = lerp_angle(truck.facing, truck.velocity.angle(), 1.0 - exp(-9.0 * delta))
	truck.rotation = truck.facing
	truck.wheel += truck.velocity.length() * delta * 0.11
	truck.queue_redraw()


## Islands are round, the lane between them is a thick line segment.
func _walkable(point: Vector2) -> bool:
	var reach := ISLAND_RADIUS - HULL
	for stop in _points:
		if point.distance_to(stop) <= reach:
			return true
	var lane := LANE_HALF - HULL
	for index in _points.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(point, _points[index], _points[index + 1])
		if point.distance_to(closest) <= lane:
			return true
	return false


func _track() -> void:
	var best: Node2D = null
	var best_distance := REACH
	for marker in markers:
		var distance: float = truck.position.distance_to(marker.position)
		if distance <= best_distance:
			best_distance = distance
			best = marker
	_set_focus(best)


func _set_focus(next: Node2D) -> void:
	if next == focused:
		return
	if focused != null:
		focused.set_highlight(false)
	focused = next

	if focused == null:
		focus_panel.visible = false
		idle_hint.visible = true
		for card in cards:
			card.visible = false
		return

	focused.set_highlight(true)
	idle_hint.visible = false
	focus_panel.visible = true
	var index: int = focused.order
	var card: Node = cards[index] if index >= 0 and index < cards.size() else null
	for candidate in cards:
		candidate.visible = candidate == card
	if focused.available:
		select(focused.level_id)
		focus_hint.text = "E or Space   start this shift     ·     Co-op and Practice are on the card"
	else:
		focus_hint.text = "This shift cannot start     ·     Drive on to another marker"


func _enter() -> void:
	if focused == null or not focused.available:
		return
	if Input.is_action_just_pressed(&"use_station") or Input.is_action_just_pressed(&"start_shift"):
		start_requested.emit(focused.level_id, false, false)


func _follow(delta: float) -> void:
	if view.size.x < 1.0:
		return
	var center := Vector2(view.size.x * 0.5, (HEADER_HEIGHT + view.size.y - PANEL_HEIGHT - PANEL_GAP) * 0.5)
	## Nudge the truck below the optical centre so the flag and caption of the
	## nearest marker clear the header bar.
	var target := center + Vector2(0.0, 54.0) - truck.position
	target.x = _clamp_axis(target.x, view.size.x, _world_size.x)
	target.y = _clamp_axis(target.y, view.size.y, _world_size.y)
	if _camera_ready:
		_camera = _camera.lerp(target, 1.0 - exp(-7.0 * delta))
	else:
		_camera = target
		_camera_ready = true
	world.position = _camera


func _clamp_axis(target: float, view_length: float, world_length: float) -> float:
	if world_length <= view_length:
		return (view_length - world_length) * 0.5
	return clampf(target, view_length - world_length, 0.0)


func _build_stops(entries: Array) -> void:
	_points.clear()
	markers.clear()
	for index in entries.size():
		var entry: Dictionary = entries[index]
		var stop := _stop_for(index)
		_points.append(stop)
		var marker: Node2D = Marker.new()
		terrain.add_child(marker)
		marker.position = stop
		marker.setup(entry.get("id"), entry.get("title", "Shift"), index,
			entry.get("available", false), int(entry.get("solo_score", 0)) > 0)
		markers.append(marker)
	_world_size = _measure(_points)
	terrain.configure(_points, _world_size)


func _stop_for(index: int) -> Vector2:
	if index < SLOTS.size():
		return SLOTS[index]
	return SLOTS[SLOTS.size() - 1] + Vector2(0.0, 300.0 * (index - SLOTS.size() + 1))


func _measure(points: Array[Vector2]) -> Vector2:
	if points.is_empty():
		return Vector2(1720.0, 960.0)
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds.end + SLACK


func _place_truck(pick: StringName) -> void:
	var index := _index_of(pick)
	if index < 0:
		index = _first_playable_index()
	if index < 0:
		index = 0
	if index < _points.size():
		truck.position = _points[index] + Vector2(0.0, 96.0)
	else:
		truck.position = Vector2(320.0, 320.0)
	truck.velocity = Vector2.ZERO
	truck.facing = -PI * 0.5
	truck.rotation = truck.facing
	truck.queue_redraw()
	_camera_ready = false


func _index_of(id: StringName) -> int:
	for index in cards.size():
		if cards[index].get("level_id") == id:
			return index
	return -1


func _first_playable_index() -> int:
	for index in cards.size():
		if cards[index].get("available"):
			return index
	return -1


func _show_progress(entries: Array) -> void:
	var playable := 0
	var cleared := 0
	for entry: Dictionary in entries:
		if entry.get("available"):
			playable += 1
			if int(entry.get("solo_score", 0)) > 0 or int(entry.get("co_op_score", 0)) > 0:
				cleared += 1
	if playable == 0:
		progress.text = "No shifts registered"
		return
	progress.text = "%d shift%s  ·  %d cleared" % [playable, "" if playable == 1 else "s", cleared]


func _clear() -> void:
	for card in cards:
		cards_root.remove_child(card)
		card.queue_free()
	cards.clear()
	for marker in markers:
		terrain.remove_child(marker)
		marker.queue_free()
	markers.clear()
	_by_id.clear()
	_points.clear()
	focused = null
	focus_panel.visible = false
	idle_hint.text = "Drive to a shift marker"


func _forward_start(id: StringName, co_op: bool, practice: bool) -> void:
	start_requested.emit(id, co_op, practice)


func _back() -> void:
	back_requested.emit()
