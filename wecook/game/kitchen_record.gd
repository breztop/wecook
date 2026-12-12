extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")

var _data := ConfigFile.new()
var _path: String


func _init(path: String) -> void:
	_path = path


func load_from_disk() -> Error:
	var error := _data.load(_path)
	return OK if error == ERR_FILE_NOT_FOUND else error


func score(co_op: bool) -> int:
	return _read_int("best_scores", _mode_key(co_op))


func stars(co_op: bool) -> int:
	return clampi(_read_int("best_stars", _mode_key(co_op)), 0, 3)


func save_result(state: State, co_op: bool) -> Error:
	return _save_result(state, _mode_key(co_op))


func online_score(players: int) -> int:
	return _read_int("best_scores", "online_%d" % players)


func save_online_result(state: State, players: int) -> Error:
	if players < 2 or players > 4:
		return ERR_INVALID_PARAMETER
	return _save_result(state, "online_%d" % players)


func _save_result(state: State, key: String) -> Error:
	if state.practice or state.phase != State.Phase.FINISHED:
		return OK
	var latest := ConfigFile.new()
	var read_error := latest.load(_path)
	if read_error == OK:
		_data = latest
	elif read_error != ERR_FILE_NOT_FOUND:
		return read_error
	var previous_score := _read_int("best_scores", key)
	var previous_stars := clampi(_read_int("best_stars", key), 0, 3)
	var best_score := maxi(previous_score, state.score)
	var best_stars := maxi(previous_stars, state.stars())
	if best_score == previous_score and best_stars == previous_stars:
		return OK
	_data.set_value("best_scores", key, best_score)
	_data.set_value("best_stars", key, best_stars)
	var temporary := "%s.%d.tmp" % [_path, OS.get_process_id()]
	var error := _data.save(temporary)
	if error == OK:
		error = DirAccess.rename_absolute(temporary, _path)
	if error != OK:
		_data.set_value("best_scores", key, previous_score)
		_data.set_value("best_stars", key, previous_stars)
		if FileAccess.file_exists(temporary):
			DirAccess.remove_absolute(temporary)
	return error


func _read_int(section: String, key: String) -> int:
	var value: Variant = _data.get_value(section, key, 0)
	return maxi(value, 0) if value is int else 0


func _mode_key(co_op: bool) -> String:
	return "co_op" if co_op else "solo"
