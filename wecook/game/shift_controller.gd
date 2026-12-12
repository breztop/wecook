extends Node

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Replication := preload("res://kitchen/world/kitchen_replication.gd")
const Definition := preload("res://game/level_definition.gd")
const Record := preload("res://game/kitchen_record.gd")
const CookInput := Kitchen.CookInput
const State := Kitchen.State
const Frame := Replication.Frame

signal authority_finished
signal online_input_blocked(blocked: bool)
signal completed(result: Result)

enum Mode { LOCAL, HOST, GUEST }

class Result:
	var state: State
	var online := false
	var roster_changed := false
	var best_score := 0


var kitchen: Kitchen
var menu_open := false

var _level_id: StringName
var _mode := Mode.LOCAL
var _record: Record
var _station_ids: Array[StringName] = []


func prepare(definition: Definition, mode: Mode, record: Record) -> bool:
	if kitchen != null and _level_id == definition.id and _mode == mode and mode == Mode.LOCAL:
		return true
	unload()
	var scene := load(definition.scene_path) as PackedScene
	if scene == null:
		return false
	var instance := scene.instantiate()
	var next := instance as Kitchen
	if next == null:
		instance.free()
		return false
	_mode = mode
	_level_id = definition.id
	_record = record
	kitchen = next
	kitchen.external_driver = is_online()
	kitchen.level_rules = definition.rules
	add_child(kitchen)
	if kitchen.state == null:
		unload()
		return false
	kitchen.shift_finished.connect(_on_authority_finished)
	if is_online():
		_station_ids = Replication.station_ids(kitchen)
	return true


func unload() -> void:
	if kitchen != null:
		remove_child(kitchen)
		kitchen.queue_free()
		kitchen = null
	_level_id = &""
	_mode = Mode.LOCAL
	_record = null
	_station_ids.clear()
	menu_open = false


func start_local(co_op: bool, practice: bool) -> void:
	menu_open = false
	kitchen.start_shift(co_op, practice)


func restart_local() -> void:
	start_local(kitchen.co_op, kitchen.state.practice)


func start_scored_local() -> void:
	start_local(kitchen.co_op, false)


func is_online() -> bool:
	return _mode != Mode.LOCAL


func is_running() -> bool:
	return kitchen != null and kitchen.state.phase == State.Phase.RUNNING and not kitchen.shift_paused


func set_menu_open(open: bool) -> void:
	menu_open = open
	if is_online():
		online_input_blocked.emit(open)
	else:
		kitchen.set_shift_paused(open)


func supports_seats(seats: Array[int]) -> bool:
	return kitchen != null and kitchen.supports_seats(seats)


func level_signature() -> int:
	return Replication.signature(kitchen, _station_ids)


func active_seats() -> Array[int]:
	return kitchen.actor_ids


func remove_actor(seat: int) -> void:
	kitchen.remove_actor(seat)


func start_host(seats: Array[int]) -> void:
	kitchen.begin_shift(seats)


func step_host(delta: float, inputs: Dictionary[int, CookInput]) -> void:
	kitchen.step_shift(delta, inputs)


func capture_frame() -> Frame:
	return Replication.capture(kitchen, _station_ids)


func start_guest(seats: Array[int], frame: Frame) -> bool:
	if not _can_apply_guest(frame, State.Phase.RUNNING):
		return false
	kitchen.begin_shift(seats)
	Replication.apply(kitchen, frame, _station_ids, true)
	return true


func update_guest(frame: Frame) -> bool:
	if not _can_apply_guest(frame, State.Phase.RUNNING):
		return false
	Replication.apply(kitchen, frame, _station_ids, false)
	return true


func finish_guest(frame: Frame) -> bool:
	if not _can_apply_guest(frame, State.Phase.FINISHED):
		return false
	Replication.apply(kitchen, frame, _station_ids, true)
	return true


func interpolate_guest(delta: float) -> void:
	if kitchen != null:
		kitchen.interpolate_replica(delta)


func complete_online(starting_players: int, roster_changed: bool) -> void:
	menu_open = false
	var result := Result.new()
	result.state = kitchen.state
	result.online = true
	result.roster_changed = roster_changed
	if not roster_changed and _record.save_online_result(result.state, starting_players) != OK:
		push_warning("Could not save the online record.")
	result.best_score = _record.online_score(starting_players)
	completed.emit(result)


func _can_apply_guest(frame: Frame, expected_phase: int) -> bool:
	return _mode == Mode.GUEST and kitchen != null and Replication.can_apply(kitchen, frame, _station_ids, expected_phase)


func _on_authority_finished() -> void:
	menu_open = false
	if _mode == Mode.HOST:
		authority_finished.emit()
		return
	var result := Result.new()
	result.state = kitchen.state
	if not result.state.practice and _record.save_result(result.state, kitchen.co_op) != OK:
		push_warning("Could not save the local record.")
	result.best_score = _record.score(kitchen.co_op)
	completed.emit(result)
