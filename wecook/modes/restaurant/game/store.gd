extends RefCounted
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const VERSION = 3
var base = "user://restaurant/"
var profile = {"best": 0, "wins": 0, "menus": [], "themes": [], "timed_records": {}}


func _init(path := ""):
	if not path.is_empty():
		base = path
	elif preload("res://game/save_policy.gd").testing():
		base += "test/"
	DirAccess.make_dir_recursive_absolute(base)
	var saved = read("profile")
	if saved.has("wins"):
		profile.merge(saved, true)


func write(key: String, data: Dictionary) -> bool:
	var path = base + key + ".save"
	var file = FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file:
		return false
	var payload = var_to_bytes({"version": VERSION, "data": data})
	file.store_32(payload.size())
	file.store_buffer(payload)
	file.close()
	if FileAccess.file_exists(path) and not load_file(path).is_empty():
		if DirAccess.copy_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


func load_file(path):
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 8 or file.get_length() > 2097152:
		return {}
	var length = file.get_32()
	if length != file.get_length() - 4:
		return {}
	var record = bytes_to_var(file.get_buffer(length))
	if (
		not record is Dictionary
		or record.get("version") not in [1, 2, VERSION]
		or not record.get("data") is Dictionary
	):
		return {}
	var data = record.data
	if record.version == 1:
		data.get_or_add("offline", [])
	return data


func read(key):
	for ext in [".save", ".save.bak"]:
		var data = load_file(base + key + ext)
		if data.is_empty():
			continue
		if key == "profile":
			return data
		if (
			data.get("phase") != "prep"
			or data.get("mode") != "career"
			or data.get("players") not in [1, 2, 3, 4]
		):
			continue
		if not data.get("stations") is Array or data.stations.is_empty():
			continue
		if data.stations.all(
			func(m):
				return (
					m is Dictionary
					and Menu.MACHINES.has(m.get("kind"))
					and m.get("cell") is Vector2i
				)
		):
			# Older saves had no accounting ledger; begin honest totals from
			# their current prep day, never reconstruct unknown prior earnings.
			data.get_or_add("variant", "endless" if data.get("endless", false) else "standard")
			data.get_or_add("daily", "")
			data.get_or_add("total_income", 0)
			data.get_or_add("total_cost", 0)
			data.get_or_add("total_tips", 0)
			data.get_or_add("accounted_day", data.day - 1)
			data.get_or_add("accounting_start_day", data.day)
			return data
	return {}


func save(slot, s, positions):
	if s.phase != "prep" or s.mode != "career" or s.moving.any(func(i): return i >= 0):
		return false
	var copy = s.duplicate(true)
	copy.paused = false
	copy.offline = []
	copy.positions = positions
	return write("slot_%d" % slot, copy)


func finish(s):
	if s.mode != "career":
		return
	profile.best = maxi(profile.best, s.day)
	profile.wins += int(s.phase == "won")
	if s.get("variant", "standard") == "timed" and s.phase == "won":
		var key := "%d/%d/%d" % [s.limit, s.players, s.family]
		var profit: int = s.total_income - s.total_cost
		var records: Dictionary = profile.timed_records
		if not records.has(key) or profit > records[key]:
			records[key] = profit
	for pair in [["menus", s.family], ["themes", s.theme]]:
		if not profile[pair[0]].has(pair[1]):
			profile[pair[0]].append(pair[1])
	write("profile", profile)
