extends RefCounted

const Order := preload("res://levels/world_order.gd")

var level_count := preload("res://levels/catalog.gd").NAMES.size()
# Zero-based boundaries. The first ten levels still use the four switches.
const GROUPS := [10, 14, 20, 26, 32, 38, 44]
const GROUP_NAMES := ["Rolling Hills", "Red Canyon", "Lake Basin", "Golden Dunes", "Snow Ridge", "Volcanic Rim"]
const COST := [3, 8, 12, 16, 18]
var stars := PackedInt32Array()
var scores := PackedInt32Array()
var all_levels := false
var gates := 0
var last := Order.level_id(0)
var path := ""


func _init() -> void:
	stars.resize(level_count)
	scores.resize(level_count)


func restore(file: String) -> void:
	path = file
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK and cfg.get_value("map", "version", 0) == 1:
		if apply(cfg.get_value("map", "data", PackedInt32Array())):
			return
		push_warning("Invalid campaign data")


func data() -> PackedInt32Array:
	var out := PackedInt32Array([last, gates])
	out.append_array(stars)
	out.append_array(scores)
	return out


func apply(values: Variant) -> bool:
	if (
		not values is PackedInt32Array
		or values.size() < 22 or values.size() % 2 or values.size() > 2 + level_count * 2
		or values[0] not in range((values.size()-2)/2)
		or values[1] not in range(16)
	):
		return false
	var count: int = (values.size()-2)/2
	for i in count:
		if values[i + 2] not in range(4) or values[i + count + 2] < 0:
			return false
	last = values[0]
	gates = values[1]
	stars = values.slice(2, count+2)
	stars.resize(level_count)
	scores = values.slice(count+2)
	scores.resize(level_count)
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
	for id in Order.IDS:
		if not Order.tutorial(id):
			n += stars[id]
	return n


func gate_missing_stop(g: int) -> int:
	var ordinary_stop := Order.stop_from_physical(g*2+1)
	if stars_at(ordinary_stop) == 0:
		return ordinary_stop
	var tutorial_stop := Order.stop_from_physical(-g-1)
	return tutorial_stop if tutorial_stop >= 0 and stars_at(tutorial_stop) == 0 else -1


func can_open(g: int) -> bool:
	return gate_missing_stop(g) == -1 and total() >= COST[g]


static func group_of(index: int) -> int:
	return GROUPS.bsearch(index, false) - 1


static func display_group_of(index: int) -> int:
	return Order.DISPLAY_GROUPS.bsearch(index, false)-1


func missing_stop(index: int) -> int:
	var group := display_group_of(index)
	var first: int = Order.stop_from_physical(9) if group == 0 else Order.DISPLAY_GROUPS[group - 1]
	for previous in range(first, Order.DISPLAY_GROUPS[group]):
		if stars_at(previous) == 0:
			return previous
	return -1


func stars_at(stop: int) -> int:
	var id := Order.level_id(stop)
	return stars[id] if id >= 0 else 0


func scores_at(stop: int) -> int:
	var id := Order.level_id(stop)
	return scores[id] if id >= 0 else 0


func available(id: int) -> bool:
	return available_stop(Order.stop_for_id(id))


func available_stop(i: int) -> bool:
	if i not in range(Order.IDS.size()):
		return false
	if all_levels or i == 0 or stars_at(i) > 0:
		return true
	var physical := Order.physical_stop(i)
	if physical >= 10:
		return missing_stop(i) == -1
	if physical < 0:
		return stars_at(i-1) > 0
	if physical % 2 == 0:
		return bool(gates & (1 << (physical / 2 - 1)))
	return stars_at(i-1) > 0 and (physical != 9 or total() >= COST[4])
