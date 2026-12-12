extends Node3D

signal shift_finished

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Controls := preload("res://game/local_input.gd")
const CookInput := Controls.CookInput
const Station := preload("res://kitchen/world/kitchen_station.gd")
const Cook := preload("res://actors/kitchen_player.gd")
const COOK_SCENE := preload("res://actors/cook.tscn")
const FIRST_SHIFT := preload("res://levels/level_01/level_01.tres")
const REACH := 0.84

@export var level_rules: State.Rules = FIRST_SHIFT

var state: State
var controls := Controls.new()
var stations: Dictionary[StringName, Station] = {}
var focused: Dictionary[int, StringName] = {}
var _hold_targets: Dictionary[int, StringName] = {}
var actor_ids: Array[int] = [1]
var co_op := false
var shift_paused := false
var external_driver := false
var layout_valid := true
var _display_positions: Dictionary[int, Vector3] = {}
var _display_angles: Dictionary[int, float] = {}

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
		if not state.register_station(station.station_id, station.kind, station.crate_ingredient):
			push_error("Invalid or duplicate station ID: %s" % station.station_id)
			layout_valid = false
			continue
		stations[station.station_id] = station
		station.item_view.state = state
	for seat in range(3, 5):
		var marker := get_node_or_null("World/Spawn%d" % seat) as Marker3D
		if marker == null:
			break
		var cook := COOK_SCENE.instantiate() as Cook
		cook.name = "Cook%d" % seat
		cook.cook_number = seat
		$World.add_child(cook)
		cooks[seat] = cook
		spawns[seat] = marker
	for cook in cooks.values():
		cook.hand_view.state = state
	_reset_cooks()
	_refresh_world()


func _physics_process(delta: float) -> void:
	if external_driver or state.phase != State.Phase.RUNNING or shift_paused:
		return
	var inputs: Dictionary[int, CookInput] = {}
	for actor_id in actor_ids:
		inputs[actor_id] = controls.sample(actor_id, co_op)
	step_shift(delta, inputs)


func start_shift(local_co_op: bool = false, practice_mode: bool = false) -> void:
	var seats: Array[int] = [1]
	if local_co_op:
		seats.append(2)
	begin_shift(seats, practice_mode)


func begin_shift(seats: Array[int], practice_mode: bool = false) -> void:
	actor_ids.assign(seats)
	actor_ids.sort()
	co_op = actor_ids.size() > 1
	state.start(actor_ids, practice_mode)
	_reset_cooks()
	set_shift_paused(false)


func supports_seats(seats: Array[int]) -> bool:
	if state == null or not layout_valid or not level_rules.validation_error().is_empty():
		return false
	for seat in seats:
		if not spawns.has(seat):
			return false
	return true


func remove_actor(seat: int) -> void:
	if seat not in actor_ids:
		return
	actor_ids.erase(seat)
	focused.erase(seat)
	_hold_targets.erase(seat)
	state.remove_actor(seat)
	_set_cook_active(cooks[seat], false)
	_refresh_world()


func apply_replica_poses(seats: Array[int], positions: PackedVector3Array, angles: PackedFloat32Array, snap: bool) -> void:
	actor_ids.assign(seats)
	for seat in cooks:
		var active := seat in seats
		var cook := cooks[seat]
		_set_cook_active(cook, active, false)
		if active:
			if snap or not _display_positions.has(seat):
				cook.global_position = positions[seat - 1]
				cook.avatar.rotation.y = angles[seat - 1]
			_display_positions[seat] = positions[seat - 1]
			_display_angles[seat] = angles[seat - 1]
		else:
			_display_positions.erase(seat)
			_display_angles.erase(seat)
	_refresh_world()


func interpolate_replica(delta: float) -> void:
	var weight := 1.0 - exp(-24.0 * delta)
	for seat in _display_positions:
		var cook := cooks[seat]
		cook.global_position = cook.global_position.lerp(_display_positions[seat], weight)
		cook.avatar.rotation.y = lerp_angle(cook.avatar.rotation.y, _display_angles[seat], weight)


func set_shift_paused(paused: bool) -> void:
	shift_paused = paused
	_hold_targets.clear()
	_refresh_world()


func _reset_cooks() -> void:
	focused.clear()
	_hold_targets.clear()
	_display_positions.clear()
	_display_angles.clear()
	for actor_id in cooks:
		var cook := cooks[actor_id]
		_set_cook_active(cook, actor_id in actor_ids)
		cook.reset_to(spawns[actor_id])
		cook.hand_view.show_item(State.EMPTY)


func _set_cook_active(cook: Cook, active: bool, solid: bool = true) -> void:
	cook.visible = active
	cook.collision_layer = 2 if active and solid else 0
	cook.collision_mask = 3 if active and solid else 0


func step_shift(delta: float, inputs: Dictionary[int, CookInput]) -> void:
	if state.phase != State.Phase.RUNNING or shift_paused:
		return
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	for actor_id in actor_ids:
		var motion := inputs[actor_id].direction
		cooks[actor_id].drive(right * motion.x + back * motion.y, delta)

	var work: Dictionary[int, StringName] = {}
	for actor_id in actor_ids:
		var cook := cooks[actor_id]
		var target := _target_for(cook)
		var input := inputs[actor_id]
		if input.use_pressed:
			_hold_targets[actor_id] = target
		if input.use_held:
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
		_refresh_world()
		return

	for actor_id in actor_ids:
		if inputs[actor_id].use_pressed:
			try_interact(actor_id, focused[actor_id])
			if state.phase == State.Phase.FINISHED:
				break
	_refresh_world()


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
					focus_mask |= 1 << (actor_id - 1)
		stations[id].render_slot(state, focus_mask)
	for actor_id in actor_ids:
		cooks[actor_id].hand_view.show_item(state.held_item(actor_id))
