extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const IO := preload("res://game/save_io.gd")

var _data := ConfigFile.new()
var _path: String


func _init(path: String) -> void:
	_path = path


func load_from_disk() -> Error:
	var next := ConfigFile.new()
	var error := IO.load_config(next, _path)
	if error == OK:
		_data = next
	return OK if error == ERR_FILE_NOT_FOUND else error


func score(co_op: bool, online := false) -> int:
	return _read_int("best_scores", co_op, online)


func stars(co_op: bool, online := false) -> int:
	return clampi(_read_int("best_stars", co_op, online), 0, 3)


func save_result(state: State, co_op: bool, online := false) -> Error:
	if state.practice or state.phase != State.Phase.FINISHED:
		return OK
	var previous_score := score(co_op, online)
	var previous_stars := stars(co_op, online)
	var best_score := maxi(previous_score, state.score)
	var best_stars := maxi(previous_stars, state.stars())
	if best_score == previous_score and best_stars == previous_stars:
		return OK
	var key := _mode_key(co_op, online)
	_data.set_value("best_scores", key, best_score)
	_data.set_value("best_stars", key, best_stars)
	if _path.is_empty():
		return OK
	var error := IO.save_config(_data, _path)
	if error != OK:
		_data.set_value("best_scores", key, previous_score)
		_data.set_value("best_stars", key, previous_stars)
	return error


func _read_int(section: String, co_op: bool, online := false) -> int:
	var value: Variant = _data.get_value(section, _mode_key(co_op, online), 0)
	return maxi(value, 0) if value is int else 0


func _mode_key(co_op: bool, online := false) -> String:
	if online:
		return "lan"
	return "co_op" if co_op else "solo"
