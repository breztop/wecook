extends Node3D

signal shift_finished

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Controls := preload("res://game/local_input.gd")
const Station := preload("res://kitchen/world/kitchen_station.gd")
const Cook := preload("res://actors/kitchen_player.gd")
const FIRST_SHIFT := preload("res://levels/level_01/level_01.tres")
const REACH := 0.84

@export var item_models: Dictionary[State.Item, PackedScene] = {}

@export var level_rules: State.Rules = FIRST_SHIFT

# Per-actor monotonic counters survive dropped snapshots. Never emit from movement replay.
enum Cue { DASH, THROW, CATCH, PICK, COUNT }
var cues := PackedInt32Array()
var effects := preload("res://kitchen/world/service_effects.gd").new()
var flight := preload("res://kitchen/world/food_flight.gd").new()
var state: State
var controls := Controls.new()
var stations: Dictionary[StringName, Station] = {}
var focused: Dictionary[int, StringName] = {}
var _hold_targets: Dictionary[int, StringName] = {}
var actor_ids: Array[int] = [1]
var co_op := false
var shift_paused := false
var networked := false
var follow_actor := 0
var view_size := 6.55
var workers := 0
const FOLLOW_RATE := 10.0

@onready var cooks: Dictionary[int, Cook] = {1: $World/Cook, 2: $World/Cook2}
@onready var spawns: Dictionary[int, Marker3D] = {1: $World/Spawn, 2: $World/Spawn2}
@onready var camera: Camera3D = $World/Camera
@onready var _overview := camera.position
@onready var _overview_size := camera.size


func _ready() -> void:
	add_child(effects)
	add_child(flight)
	flight.caught.connect(mark.bind(Cue.CATCH))
	flight.thrown.connect(mark.bind(Cue.THROW))
	flight.picked.connect(mark.bind(Cue.PICK))
	controls.install_actions()
	if level_rules == null:
		push_error("Assign a level resource to the kitchen scene.")
		set_physics_process(false)
		return
	state = State.new(level_rules)
	var config_error := level_rules.validation_error()
	if not config_error.is_empty():
		push_error(config_error)
		set_physics_process(false)
		return
	for child in $World/Stations.get_children():
		var station := child as Station
		if station == null:
			continue
		if not state.register_station(station.station_id, station.kind, station.crate_item):
			push_error("Invalid or duplicate station ID: %s" % station.station_id)
			continue
		stations[station.station_id] = station
		station.item_view.models = item_models
	for cook in cooks.values():
		cook.hand_view.models = item_models
	_reset_cooks()
	refresh_world()


# Camera movement is local presentation, independent of network prediction.
func set_view(actor: int) -> void:
	follow_actor = actor
	camera.size = view_size if actor else _overview_size
	camera.position = _camera_target() if actor else _overview
	set_process(actor != 0)


func _camera_target() -> Vector3:
	var cook := cooks[follow_actor]
	var at := cook.position + cook.velocity.slide(Vector3.UP).limit_length(4.8) * 0.055
	# Keep the chef and adjacent stations inside the gap between the touch controls.
	return _overview + Vector3(clampf(at.x, -4.85, 4.85), 0, clampf(at.z, -2.85, 2.85))


func _process(delta: float) -> void:
	if follow_actor and not shift_paused and state.phase == State.Phase.RUNNING:
		var target := _camera_target()
		camera.position += (target - camera.position).move_toward(Vector3.ZERO, 0.10) * (1.0 - exp(-FOLLOW_RATE * delta))
		# Limit lag during a dash or a large correction from the host.
		camera.position = target + (camera.position - target).limit_length(0.85)


func _physics_process(delta: float) -> void:
	if not networked and state.phase == State.Phase.RUNNING and not shift_paused:
		_step(delta)
		refresh_world()


func start_shift(local_co_op: bool = false, practice_mode: bool = false) -> void:
	co_op = local_co_op
	actor_ids.assign([1, 2] if co_op else [1])
	state.start(actor_ids, practice_mode)
	_reset_cooks()
	set_shift_paused(false)


func set_shift_paused(paused: bool) -> void:
	shift_paused = paused
	workers = 0
	controls.buffer.clear()
	_hold_targets.clear()
	refresh_world()


func mark(actor: int, cue: Cue) -> void:
	cues[(actor - 1) * Cue.COUNT + cue] += 1


func _reset_cooks() -> void:
	effects.reset()
	cues.resize(2 * Cue.COUNT)
	cues.fill(0)
	flight.reset()
	focused.clear()
	_hold_targets.clear()
	for actor_id in cooks:
		var active := actor_id in actor_ids
		var cook := cooks[actor_id]
		cook.visible = active
		cook.collision_layer = 2 if active else 0
		cook.collision_mask = 3 if active else 0
		cook.reset_to(spawns[actor_id])
		cook.hand_view.show_item(State.Item.EMPTY)


func _step(delta: float) -> void:
	for actor_id in actor_ids:
		var direction := controls.movement(actor_id, co_op)
		if controls.dash_pressed(actor_id) and try_dash(actor_id, direction):
			_hold_targets.erase(actor_id)
		drive_actor(actor_id, direction, delta)
		flight.aiming[actor_id] = controls.throwing(actor_id)
		if controls.released_throw(actor_id) and flight.launch(actor_id, direction):
			_hold_targets.erase(actor_id)
	var presses: Array[int] = []
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var ground := flight.nearby(actor_id)
		var target := target_for(cook)
		if controls.consume_use(actor_id, ground != 0 or target != &"", delta) and cook.dash_left <= 0:
			presses.append(actor_id)
			if not ground and target:
				_hold_targets[actor_id] = target
		if not controls.use_held(actor_id):
			_hold_targets.erase(actor_id)
	advance_work(delta, _hold_targets)
	for actor_id in presses:
		if state.phase != State.Phase.RUNNING:
			break
		var ground := flight.nearby(actor_id)
		if ground:
			flight.pick(actor_id, ground)
		else:
			try_interact(actor_id, focused[actor_id])


func try_dash(actor: int, direction: Vector2) -> bool:
	if actor not in actor_ids or shift_paused or state.phase != State.Phase.RUNNING:
		return false
	var cook := cooks[actor]
	if cook.cooldown > 0.0001:
		return false
	mark(actor, Cue.DASH)
	cook.dash(Vector3(direction.x, 0, direction.y))
	return true


func drive_actor(actor_id: int, motion: Vector2, delta: float) -> void:
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	cooks[actor_id].drive(right * motion.x + back * motion.y, delta)


# Network presses are resolved once by the host. Held work still uses the same
# range and station checks as keyboard input.
func advance_work(delta: float, holds: Dictionary[int, StringName]) -> void:
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var locked: StringName = holds.get(actor_id, &"")
		if _can_reach(cook, locked):
			focused[actor_id] = locked
		else:
			holds.erase(actor_id)
	flight.advance(delta, holds)
	state.advance(delta, holds)
	workers = 0
	for id in holds:
		if state.held_item(id) == State.Item.EMPTY:
			workers |= id
	for actor_id in actor_ids:
		if not holds.has(actor_id):
			focused[actor_id] = target_for(cooks[actor_id])
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()


func try_interact(actor_id: int, station_id: StringName) -> bool:
	if state.phase != State.Phase.RUNNING or shift_paused or actor_id not in actor_ids:
		return false
	if not _can_reach(cooks[actor_id], station_id):
		return false
	var cook := cooks[actor_id]
	if cook.dash_left > 0:
		return false
	cook.face(stations[station_id].horizontal_offset(cook.global_position))
	cook.reach()
	if not state.can_use(actor_id, station_id):
		state._announce(actor_id, state.action_hint(actor_id, station_id))
	state.interact(actor_id, station_id)
	# The network host commits the station revision and logs the action first.
	if not networked and state.phase == State.Phase.FINISHED:
		_on_shift_finished()
	return true


func _can_reach(cook: Cook, station_id: StringName) -> bool:
	var station: Station = stations.get(station_id)
	return station != null and station.horizontal_offset(cook.global_position).length() <= REACH


# The guest moves ahead of the last host snapshot. Preview the station the
# next press will actually target, keeping active work locked to the host.
func preview_guest_target() -> void:
	if flight.replica and not shift_paused and state.phase == State.Phase.RUNNING and not (workers & 2):
		focused[2] = target_for(cooks[2])


func target_for(cook: Cook) -> StringName:
	if cook.dash_left > 0 or flight.nearby(cook.cook_number):
		return &""
	var best_rank := INF
	var best: StringName = &""
	for id in stations:
		var offset := stations[id].horizontal_offset(cook.global_position)
		var distance := offset.length()
		if distance > REACH:
			continue
		var rank := distance - offset.normalized().dot(cook.facing) * 0.24
		if state.can_use(cook.cook_number, id):
			rank -= 0.20 if stations[id].kind == State.Kind.COUNTER else 0.55
			if stations[id].kind in [State.Kind.HATCH, State.Kind.STOVE]:
				rank -= 0.25
		if focused.get(cook.cook_number, &"") == id:
			rank -= 0.09
		if rank < best_rank:
			best = id
			best_rank = rank
	return best


func _on_shift_finished() -> void:
	flight.reset()
	focused.clear()
	_hold_targets.clear()
	shift_finished.emit()


func refresh_world() -> void:
	flight.render()
	for id in stations:
		var focus_mask := 0
		if not shift_paused and state.phase == State.Phase.RUNNING:
			for actor_id in actor_ids:
				if focused.get(actor_id, &"") == id:
					focus_mask |= actor_id
		stations[id].render_slot(state, focus_mask, flight.replica and not shift_paused)
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		cook.celebrating = state.phase == State.Phase.FINISHED and (state.practice or state.stars() > 0)
		cook.aiming = flight.aiming[actor_id] and (state.held_item(actor_id) in State.RAW or state.held_item(actor_id) in State.CHOPPED)
		cook.set_process(not shift_paused and (state.phase == State.Phase.RUNNING or cook.celebrating))
		var slot: State.Slot = state.slots.get(focused.get(actor_id, &""))
		cook.work_time = -1.0
		if workers & actor_id and slot != null and slot.working and state.held_item(actor_id) == State.Item.EMPTY:
			if (slot.kind == State.Kind.PREP and slot.item in State.RAW) or (slot.kind == State.Kind.SINK and state.dirty_plates > 0):
				cook.washing = slot.kind == State.Kind.SINK
				cook.work_time = slot.timer
		cook.hand_view.show_item(state.held_item(actor_id))
	effects.sample()
