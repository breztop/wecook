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

var state: State
var controls := Controls.new()
var stations: Dictionary[StringName, Station] = {}
var focused: Dictionary[int, StringName] = {}
var _hold_targets: Dictionary[int, StringName] = {}
var actor_ids: Array[int] = [1]
var co_op := false
var shift_paused := false
var networked := false

@onready var cooks: Dictionary[int, Cook] = {1: $World/Cook, 2: $World/Cook2}
@onready var spawns: Dictionary[int, Marker3D] = {1: $World/Spawn, 2: $World/Spawn2}
@onready var camera: Camera3D = $World/Camera


func _ready() -> void:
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
	_hold_targets.clear()
	refresh_world()


func _reset_cooks() -> void:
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
		drive_actor(actor_id, controls.movement(actor_id, co_op), delta)
	for actor_id in actor_ids:
		if controls.use_pressed(actor_id):
			_hold_targets[actor_id] = target_for(cooks[actor_id])
		if not controls.use_held(actor_id):
			_hold_targets.erase(actor_id)
	advance_work(delta, _hold_targets)
	for actor_id in actor_ids:
		if state.phase != State.Phase.RUNNING:
			break
		if controls.use_pressed(actor_id):
			try_interact(actor_id, focused[actor_id])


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
			focused[actor_id] = target_for(cook)
	state.advance(delta, holds)
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()


func try_interact(actor_id: int, station_id: StringName) -> bool:
	if state.phase != State.Phase.RUNNING or shift_paused or actor_id not in actor_ids:
		return false
	if not _can_reach(cooks[actor_id], station_id):
		return false
	cooks[actor_id].reach()
	state.interact(actor_id, station_id)
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()
	return true


func _can_reach(cook: Cook, station_id: StringName) -> bool:
	var station: Station = stations.get(station_id)
	return station != null and station.horizontal_offset(cook.global_position).length() <= REACH


func target_for(cook: Cook) -> StringName:
	var best_rank := INF
	var best: StringName = &""
	for id in stations:
		var offset := stations[id].horizontal_offset(cook.global_position)
		var distance := offset.length()
		if distance > REACH:
			continue
		var rank := distance - offset.normalized().dot(cook.facing) * 0.18
		if rank < best_rank:
			best = id
			best_rank = rank
	return best


func _on_shift_finished() -> void:
	focused.clear()
	_hold_targets.clear()
	shift_finished.emit()


func refresh_world() -> void:
	for id in stations:
		var focus_mask := 0
		if not shift_paused and state.phase == State.Phase.RUNNING:
			for actor_id in actor_ids:
				if focused.get(actor_id, &"") == id:
					focus_mask |= actor_id
		stations[id].render_slot(state, focus_mask)
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		cook.set_process(not shift_paused and state.phase == State.Phase.RUNNING)
		var slot: State.Slot = state.slots.get(focused.get(actor_id, &""))
		cook.work_time = -1.0
		if slot != null and slot.working and state.held_item(actor_id) == State.Item.EMPTY:
			if (slot.kind == State.Kind.PREP and slot.item in State.RAW) or (slot.kind == State.Kind.SINK and state.dirty_plates > 0):
				cook.work_time = slot.timer
		cook.hand_view.show_item(state.held_item(actor_id))
