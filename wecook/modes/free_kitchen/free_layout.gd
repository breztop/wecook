extends RefCounted
## Storage and layout-model validation, separate from campaign saves/protocol.
const Core := preload("res://kitchen/layout/layout_core.gd")
const COLS := 11
const ROWS := 8
const BOUNDS := Rect2i(0, 0, COLS, ROWS)
const STEP := 1.18
const ORIGIN := Vector2(-5.9, -4.13)
const RESERVED := [Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)]
const DIR := "user://free_kitchen_layouts"
const VERSION := 2

static func point(cell: Vector2i) -> Vector3:
	return Core.world(Vector2(cell), STEP, ORIGIN)


static func cell_at(world_point: Vector3) -> Vector2i:
	return Core.grid(world_point, STEP, ORIGIN)


static func inside(cell: Vector2i) -> bool:
	return BOUNDS.has_point(cell)


# turn is root yaw in quarter-turns: 0/+Z, 1/+X, 2/-Z, 3/-X.
# Pass player-facing side is local +Z; outgoing serving side is local -Z.
static func record(id: String, type: String, stock: int, at: Vector2i, turn := 0) -> Dictionary:
	return {"id": id, "type": type, "stock": stock, "cell": [at.x, at.y], "turn": turn}


static func cell_of(item: Dictionary) -> Vector2i:
	return Vector2i(int(item.cell[0]), int(item.cell[1]))


static func _footprint(item: Dictionary) -> Array:
	return [cell_of(item)]


static func occupied(layout: Array, cell: Vector2i, except_id := "") -> int:
	return Core.index_at(layout, cell, _footprint, func(r): return r.id == except_id)


static func can_place(layout: Array, cell: Vector2i, except_id := "") -> bool:
	return Core.fits([cell], {}, BOUNDS, RESERVED) and occupied(layout, cell, except_id) < 0


static func edit_plan(layout: Array, selected: int, target: int, cell: Vector2i, rotate: bool) -> Dictionary:
	return Core.edit_plan(layout, selected, target, cell, rotate, true, "turn",
		func(c): return [c.x, c.y],
		func(id, next): return Core.Placement.CLEAR if can_place(layout, cell_of(next), layout[id].id) else Core.Placement.BLOCKED)


static func proposal(item: Dictionary, cell: Vector2i, rotate: bool) -> Dictionary:
	return Core.proposal(item, cell, rotate, "turn", func(c): return [c.x, c.y])


static func structure_error(layout: Variant, valid_types: Dictionary, stocks: Array) -> String:
	# Validate shape and integer fields before any resource lookup/scene creation.
	if not layout is Array or layout.size() > COLS * ROWS - RESERVED.size():
		return "Invalid layout size"
	var ids := {}
	var cells := {}
	for value in layout:
		if not value is Dictionary:
			return "Invalid station entry"
		var r: Dictionary = value
		for key in ["id", "type", "stock", "cell", "turn"]:
			if not r.has(key):
				return "Missing station field"
		if not r.id is String or r.id.length() > 48 or not r.id.is_valid_identifier() or ids.has(r.id):
			return "Invalid or duplicate station ID"
		if not r.type is String or not valid_types.has(r.type):
			return "Unsupported station type"
		if not _integer(r.stock) or (r.type in ["crate", "catch"] and int(r.stock) not in stocks) or (r.type not in ["crate", "catch"] and int(r.stock) != 0):
			return "Invalid ingredient stock"
		if not r.cell is Array or r.cell.size() != 2 or not _integer(r.cell[0]) or not _integer(r.cell[1]):
			return "Invalid station cell"
		if not _integer(r.turn) or int(r.turn) < 0 or int(r.turn) > 3:
			return "Invalid facing"
		var cell := cell_of(r)
		if not inside(cell) or cell in RESERVED or cells.has(cell):
			return "Occupied, outside or reserved cell"
		ids[r.id] = true
		cells[cell] = true
	return ""


static func _integer(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v) and v == floor(v))


static func reachable_error(layout: Array) -> String:
	var reached := Core.routes(BOUNDS, Core.occupied(layout, _footprint), Vector2i(5, 4))
	for r in layout:
		if not Core.adjacent_reachable(cell_of(r), reached):
			return "Blocked station: " + r.id
	return ""


static func valid_name(value: String) -> bool:
	if value.length() < 1 or value.length() > 32:
		return false
	for i in value.length():
		var c := value.unicode_at(i)
		if not (c >= 48 and c <= 57 or c >= 65 and c <= 90 or c >= 97 and c <= 122 or c in [45, 95] or c >= 0x3400 and c <= 0x9fff):
			return false
	return true


static func names(directory := DIR) -> PackedStringArray:
	var result := PackedStringArray()
	var access := DirAccess.open(ProjectSettings.globalize_path(directory))
	if access:
		for name in access.get_files():
			if name.ends_with(".json") and valid_name(name.get_basename()):
				result.append(name.get_basename())
	result.sort()
	return result


static func save_named(name: String, preset: StringName, layout: Array, directory := DIR, private_sync := true) -> Error:
	if not valid_name(name):
		return ERR_INVALID_PARAMETER
	var result := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	if result != OK:
		return result
	var path := ProjectSettings.globalize_path(directory.path_join(name + ".json"))
	var tmp := path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if not out:
		return FileAccess.get_open_error()
	var old := load_named(name, directory)
	var canonical := []
	for r in layout:
		canonical.append(record(str(r.id), str(r.type), int(r.stock), cell_of(r), int(r.turn)))
	var payload := {"preset": String(preset), "stations": canonical, "private_sync": private_sync}
	var digest := JSON.stringify(payload, "", true, true).sha256_text()
	var layout_id: String = old.get("layout_id", "")
	if layout_id.is_empty():
		layout_id = Crypto.new().generate_random_bytes(16).hex_encode()
	var revision: int = int(old.get("revision", 0))
	if old.get("content_hash", "") != digest:
		revision += 1
	payload.merge({"version": VERSION, "layout_id": layout_id, "revision": maxi(1, revision), "content_hash": digest, "name": name})
	out.store_string(JSON.stringify(payload))
	out.flush()
	out.close()
	return DirAccess.rename_absolute(tmp, path)


static func load_named(name: String, directory := DIR) -> Dictionary:
	if not valid_name(name):
		return {}
	var file := FileAccess.open(ProjectSettings.globalize_path(directory.path_join(name + ".json")), FileAccess.READ)
	if not file or file.get_length() > 65536:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or (not _integer(parsed.get("version")) or int(parsed.version) not in [1, VERSION]) or not parsed.get("preset") is String or not parsed.get("stations") is Array:
		return {}
	if int(parsed.version) == VERSION:
		if not parsed.get("layout_id") is String or parsed.layout_id.length() != 32 or not parsed.layout_id.is_valid_hex_number(false) or not _integer(parsed.get("revision")) or int(parsed.revision) < 1 or not parsed.get("private_sync") is bool:
			return {}
		var payload := {"preset": parsed.preset, "stations": parsed.stations, "private_sync": parsed.private_sync}
		if JSON.stringify(payload, "", true, true).sha256_text() != parsed.get("content_hash"):
			# JSON deserializes integer numerics as floats; canonicalize station records.
			var normalized := []
			for raw in parsed.stations:
				if not raw is Dictionary or not raw.get("cell") is Array or raw.cell.size() != 2 or not _integer(raw.cell[0]) or not _integer(raw.cell[1]) or not _integer(raw.get("stock")) or not _integer(raw.get("turn")):
					return {}
				normalized.append(record(str(raw.get("id","")), str(raw.get("type","")), int(raw.stock), Vector2i(int(raw.cell[0]), int(raw.cell[1])), int(raw.turn)))
			payload.stations = normalized
			if JSON.stringify(payload, "", true, true).sha256_text() != parsed.get("content_hash"):
				return {}
			parsed.stations = normalized
	return parsed


static func delete_named(name: String, directory := DIR) -> Error:
	if not valid_name(name):
		return ERR_INVALID_PARAMETER
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(directory.path_join(name + ".json")))
