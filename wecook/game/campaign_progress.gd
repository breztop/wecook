extends RefCounted

const COST := [3, 7, 11, 16]
var stars := PackedInt32Array()
var scores := PackedInt32Array()
var gates := 0
var last := 0
var path := ""


func _init() -> void:
	stars.resize(10)
	scores.resize(10)


func restore(game, file: String) -> void:
	path = file
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK and cfg.get_value("map", "version", 0) == 1:
		if apply(cfg.get_value("map", "data", PackedInt32Array())):
			return
		push_warning("Invalid campaign data, recovering from records")
	# Only migrate legacy records once. Guest results must not advance this world.
	for i in 10:
		var record = game.record_for(i)
		stars[i] = maxi(record.stars(true), record.stars(true, true))
		scores[i] = maxi(record.score(true), record.score(true, true))
		if stars[i]:
			gates |= (1 << (i / 2)) - 1
			last = i
	save()


func data() -> PackedInt32Array:
	var out := PackedInt32Array([last, gates])
	out.append_array(stars)
	out.append_array(scores)
	return out


func apply(values: Variant) -> bool:
	if (
		not values is PackedInt32Array
		or values.size() != 22
		or values[0] not in range(10)
		or values[1] not in range(16)
	):
		return false
	for i in 10:
		if values[i + 2] not in range(4) or values[i + 12] < 0:
			return false
	last = values[0]
	gates = values[1]
	stars = values.slice(2, 12)
	scores = values.slice(12)
	return true


func save() -> void:
	if path.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("map", "version", 1)
	cfg.set_value("map", "data", data())
	if cfg.save(path + ".tmp") != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		push_warning("Campaign save failed")


func total() -> int:
	var n := 0
	for value in stars:
		n += value
	return n


func can_open(g: int) -> bool:
	return stars[g * 2 + 1] > 0 and total() >= COST[g]


func available(i: int) -> bool:
	if i == 0 or stars[i] > 0:
		return true
	if i % 2 == 0:
		return bool(gates & (1 << (i / 2 - 1)))
	return stars[i - 1] > 0 and (i != 9 or total() >= 20)
