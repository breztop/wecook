extends RefCounted
const IO := preload("res://game/save_io.gd")
const FILE_LIMIT := 2097152
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Course = preload("res://modes/restaurant/data/tutorial_course.gd")
const VERSION = 7
var base = "user://restaurant_v7/"
var profile = {"best": 0, "wins": 0, "menus": [], "themes": [], "timed_records": {}, "lesson_records": {}}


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
	if not _valid(key, data):
		return false
	return IO.save_record(base + key + ".save", data, VERSION, FILE_LIMIT,
		func(path): return _valid(key, load_file(path))) == OK


func load_file(path):
	return IO.read_record(path, VERSION, FILE_LIMIT)


static func _finite_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _valid(key: String, data: Dictionary) -> bool:
	if data.is_empty():
		return false
	if key == "profile":
		# Missing optional fields retain the current-version defaults.
		if not data.get("wins") is int or data.wins < 0:
			return false
		for k in profile:
			if data.has(k) and typeof(data[k]) != typeof(profile[k]):
				return false
		if not data.get("timed_records", {}).values().all(func(v): return v is int):
			return false
		if not data.get("lesson_records", {}).values().all(func(v): return v is Dictionary):
			return false
		return true
	if data.get("phase") != "prep" or data.get("mode") != "career" or not data.get("players") is int or data.players not in [1, 2, 3, 4]:
		return false
	if not data.get("family") is int or data.family not in range(Menu.Book.FAMILIES.size()):
		return false
	# These per-player arrays are indexed immediately on resume.
	for k in ["hands", "hand_heat", "hand_units", "moving", "positions"]:
		if not data.get(k) is Array or data[k].size() != data.players:
			return false
	for p in data.players:
		if not data.hands[p] is String or not _finite_number(data.hand_heat[p]) or not data.hand_units[p] is int or data.moving[p] != -1 or not data.positions[p] is Vector3:
			return false
	return data.get("stations") is Array and not data.stations.is_empty() and data.stations.all(
		func(m):
			return m is Dictionary and Menu.MACHINES.has(m.get("kind")) and m.get("cell") is Vector2i and m.get("rot") is int and m.get("item") is String and _finite_number(m.get("time")) and m.get("units") is int and m.get("level") is int and m.get("guest") is int)


func read(key):
	for ext in [".save", ".save.bak"]:
		var data: Dictionary = load_file(base + key + ext)
		if _valid(key, data):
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
	# Teaching courses are short standalone runs, not career save slots.
	# Keep completed progress by stable wire/map stop, so appended
	# lessons do not overwrite a previous course or management record.
	if s.mode=="quick":
		if s.phase!="won" or s.chapter<1 or s.chapter>Course.NAMES.size():return
		var stop:=str(Course.stop_for_chapter(s.chapter))
		if not profile.lesson_records is Dictionary:profile.lesson_records={}
		var records:Dictionary=profile.lesson_records
		var previous:Dictionary=records.get(stop,{})
		if s.served>previous.get("served",-1):
			records[stop]={"chapter":s.chapter,"days":s.day,"served":s.served}
			write("profile",profile)
		return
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
