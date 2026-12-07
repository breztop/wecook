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
	_refresh_world()


func _physics_process(delta: float) -> void:
	if state.phase == State.Phase.RUNNING and not shift_paused:
		_step(delta)
		_refresh_world()


func start_shift(local_co_op: bool = false, practice_mode: bool = false) -> void:
	co_op = local_co_op
	actor_ids.assign([1, 2] if co_op else [1])
	state.start(actor_ids, practice_mode)
	_reset_cooks()
	set_shift_paused(false)


func set_shift_paused(paused: bool) -> void:
	shift_paused = paused
	_hold_targets.clear()
	_refresh_world()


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
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	for actor_id in actor_ids:
		var motion := controls.movement(actor_id, co_op)
		cooks[actor_id].drive(right * motion.x + back * motion.y, delta)

	var work: Dictionary[int, StringName] = {}
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var target := _target_for(cook)
		var action := controls.use_action(actor_id)
		if Input.is_action_just_pressed(action):
			_hold_targets[actor_id] = target
		if Input.is_action_pressed(action):
			var locked: StringName = _hold_targets.get(actor_id, &"")
			if _can_reach(cook, locked):
				target = locked
				work[actor_id] = locked
			else:
				_hold_targets.erase(actor_id)
		else:
			_hold_targets.erase(actor_id)
		focused[actor_id] = target

	state.advance(delta, work)
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()
		return

	for actor_id in actor_ids:
		if Input.is_action_just_pressed(controls.use_action(actor_id)):
			try_interact(actor_id, focused[actor_id])
			if state.phase == State.Phase.FINISHED:
				return


# A future host may call this with its own authoritative actor and station IDs.
func try_interact(actor_id: int, station_id: StringName) -> bool:
	if state.phase != State.Phase.RUNNING or shift_paused or actor_id not in actor_ids:
		return false
	if not _can_reach(cooks[actor_id], station_id):
		return false
	state.interact(actor_id, station_id)
	if state.phase == State.Phase.FINISHED:
		_on_shift_finished()
	return true


func _can_reach(cook: Cook, station_id: StringName) -> bool:
	var station: Station = stations.get(station_id)
	return station != null and station.horizontal_offset(cook.global_position).length() <= REACH


func _target_for(cook: Cook) -> StringName:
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


func _refresh_world() -> void:
	for id in stations:
		var focus_mask := 0
		if not shift_paused and state.phase == State.Phase.RUNNING:
			for actor_id in actor_ids:
				if focused.get(actor_id, &"") == id:
					focus_mask |= actor_id
		stations[id].render_slot(state, focus_mask)
	for actor_id in actor_ids:
		cooks[actor_id].hand_view.show_item(state.held_item(actor_id))
