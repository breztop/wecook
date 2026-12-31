extends RefCounted
## Shared synchronous local-save I/O. Modes own their schema and validation;
## a failed write never replaces the prior committed record.
const CONFIG_LIMIT := 1024 * 1024

static func read_bounded(path: String, limit: int) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > limit:
		return PackedByteArray()
	var length := file.get_length()
	var data := file.get_buffer(length)
	file.close()
	return data if data.size() == length else PackedByteArray()


static func load_config(cfg: ConfigFile, path: String) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var bytes := read_bounded(path, CONFIG_LIMIT)
	return ERR_FILE_CANT_READ if bytes.is_empty() else cfg.parse(bytes.get_string_from_utf8())


static func save_config(cfg: ConfigFile, path: String) -> Error:
	return save_bytes(path, cfg.encode_to_text().to_utf8_buffer(), CONFIG_LIMIT)


static func read_json(path: String, limit: int) -> Dictionary:
	var bytes := read_bounded(path, limit)
	if bytes.is_empty():
		return {}
	var json := JSON.new()
	var data: Variant = json.data if json.parse(bytes.get_string_from_utf8()) == OK else null
	return data if data is Dictionary else {}


static func save_json(path: String, data: Dictionary, limit: int) -> Error:
	return save_bytes(path, JSON.stringify(data).to_utf8_buffer(), limit)


static func read_record(path: String, version: int, limit: int) -> Dictionary:
	var bytes := read_bounded(path, limit)
	if bytes.size() < 8 or bytes.decode_u32(0) != bytes.size() - 4:
		return {}
	var record: Variant = bytes_to_var(bytes.slice(4))
	if not record is Dictionary or record.get("version") != version or not record.get("data") is Dictionary:
		return {}
	return record.data


static func save_record(path: String, data: Dictionary, version: int, limit: int, backup_valid := Callable()) -> Error:
	var payload := var_to_bytes({"version": version, "data": data})
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, payload.size())
	bytes.append_array(payload)
	return save_bytes(path, bytes, limit, backup_valid)


static func save_bytes(path: String, bytes: PackedByteArray, limit: int, backup_valid := Callable()) -> Error:
	if path.is_empty() or bytes.size() > limit:
		return ERR_INVALID_PARAMETER
	var absolute := ProjectSettings.globalize_path(path)
	var error := DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	if error != OK:
		return error
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.flush()
	error = file.get_error()
	file.close()
	# Only the last valid record may replace a recovery backup. Stage the
	# backup too, so an interrupted copy cannot damage the previous backup.
	if error == OK and backup_valid.is_valid() and backup_valid.call(absolute):
		var backup_temp := absolute + ".bak.tmp"
		error = DirAccess.copy_absolute(absolute, backup_temp)
		if error == OK:
			error = DirAccess.rename_absolute(backup_temp, absolute + ".bak")
		if error != OK:
			DirAccess.remove_absolute(backup_temp)
	if error == OK:
		error = DirAccess.rename_absolute(temporary, absolute)
	if error != OK:
		DirAccess.remove_absolute(temporary)
	return error
