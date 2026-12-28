extends Resource
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const NAMES = ["街角小店", "长街餐厅", "中庭餐厅", "双区厨房", "花园餐厅", "城市大店"]
const THEMES = ["CITY", "COUNTRY", "ALPINE", "AUTUMN", "TURBO", "WITCH", "BANQUET", "ROMANTIC"]
const TITLES = ["街角", "田园", "雪山", "金秋", "工业", "魔法", "宴会", "浪漫"]
const SPAWNS = [Vector2i(-1, -2), Vector2i(1, -2), Vector2i(-3, -2), Vector2i(3, -2)]
const WALLS = [
	[-5, -4, 4, 5],
	[-6, -5, -4, -3, 2, 3, 4, 5, 6],
	[-6, -5, -1, 0, 1, 5, 6],
	[-5, -4, -2, -1, 0, 1, 2, 4, 5],
	[-6, -5, -4, 0, 4, 5, 6],
	[-6, -3, 3, 6]
]
const SEATING = [
	[-4, -3, 3, 4], [-5, -4, -3, -2], [-2, -1, 1, 2], [-5, -4, 4, 5], [-4, -3, 2, 3], [2, 3, 4, 5]
]


static func machine(kind: String, cell: Vector2i, rot := 0) -> Dictionary:
	return {
		"kind": kind,
		"cell": cell,
		"rot": rot,
		"item": "",
		"time": 0.0,
		"guest": -1,
		"level": 1,
		"units": 0
	}


static func make(layout: int, family: int, seed_value: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	for attempt in 9:
		var plan = layout if attempt < 8 else 0
		var flip = 1 if rng.randi_range(0, 1) or attempt == 8 else -1
		var rows = []
		var keys = Menu.required(family) + ["counter", "counter", "rack", "sink", "trash"]
		var spaces = []
		for x in range(-6, 7):
			spaces.append(Vector2i(x * flip, -4))
		for x in [-6, 6]:
			spaces.append(Vector2i(x, -1))
			spaces.append(Vector2i(x, -2))
		var offset = rng.randi_range(0, maxi(0, 13 - keys.size()))
		for i in keys.size():
			rows.append(machine(keys[i], spaces[i + offset]))
		for x in WALLS[plan]:
			rows.append(machine("window" if absi(x) == 4 else "wall", Vector2i(x * flip, 0)))
		var z = 2
		for x in SEATING[plan]:
			var table = machine("table", Vector2i(x * flip, z))
			table.detached = true
			rows.append(table)
			rows.append(machine("chair", table.cell + Vector2i.DOWN, 2))
		if Map.accessible(rows, SPAWNS):
			ensure_pickup(rows, SPAWNS)
			return rows
	return []

# Reuse the existing two-cell serving fixture, near the front door. A
# legacy or crowded layout can remain dine-in-only if no valid slot exists.
static func ensure_pickup(stations: Array, players: Array) -> bool:
	for m in stations:
		if m.kind == "pass" and m.get("pickup", false):
			return false
	for z in [4, 3, 2]:
		for x in [-2, 1, -4, 3, -6, 5, -5, 4, -3, 2, -1, 0]:
			var m := machine("pass", Vector2i(x, z))
			m.pickup = true
			if not Map.fits(stations, m) or Map.blocks(m).any(func(c): return players.has(c)):
				continue
			var next := stations + [m]
			if not Map.accessible(next, players):
				continue
			if Map.pickup_route(Map.routes(next), m).is_empty():
				continue
			stations.append(m)
			return true
	return false


static func seats(stations: Array) -> Dictionary:
	var taken = Map.occupied(stations)
	var out = {}
	for i in stations.size():
		var m = stations[i]
		if m.kind == "table" and not m.get("detached", false):
			out[i] = Map.chair(m)
		if m.kind == "chair":
			var id = taken.get(Map.chair(m), -1)
			if id >= 0 and stations[id].kind == "table" and stations[id].get("detached", false):
				out[id] = m.cell
	return out


static func clusters(stations: Array, available: Dictionary) -> Array:
	var groups = []
	var by_cell = {}
	for id in available:
		by_cell[stations[id].cell] = id
	while not by_cell.is_empty():
		var queue = [by_cell.keys()[0]]
		var group = []
		while queue and group.size() < 4:
			var c = queue.pop_front()
			if not by_cell.has(c):
				continue
			group.append(by_cell[c])
			by_cell.erase(c)
			for d in Map.DIRECTIONS:
				queue.append(c + d)
		groups.append(group)
	return groups
