extends Resource
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Seed := preload("res://modes/restaurant/data/restaurant_seed.gd")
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
		"item": preload("res://modes/restaurant/rules/cooking.gd").initial_item(kind),
		"time": 0.0,
		"guest": -1,
		"level": 1,
		"units": 0
	}


static func _shuffle_cells(cells: Array[Vector2i],rng: RandomNumberGenerator):
	# Array.shuffle uses global randomness; use this run's stream instead.
	for i in range(cells.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var item := cells[i]
		cells[i] = cells[j]
		cells[j] = item


static func make(layout: int, family: int, seed_value: int, lesson_dishes := []) -> Array:
	if layout not in range(WALLS.size()): return []
	var rng := Seed.stream(seed_value,Seed.DOMAIN_LAYOUT,layout,family)
	var keys = (Menu.required(family) if lesson_dishes.is_empty() else Menu.required_for(lesson_dishes)) + ["counter", "counter", "rack", "sink", "trash"]
	# Keep the requested venue, including its walls and seats, on every attempt.
	# A few safe seeded candidate orders give variation; final two attempts use
	# known rear-first traversal in each orientation instead of changing venue.
	for attempt in 10:
		var plan = layout
		var flip = (1 if rng.randi_range(0,1) else -1) if attempt < 8 else (1 if attempt == 8 else -1)
		var rows := []
		for x in WALLS[plan]:
			rows.append(machine("window" if absi(x) == 4 else "wall",Vector2i(x * flip,0)))
		for x in SEATING[plan]:
			var table := machine("table",Vector2i(x * flip,2))
			table.detached = true
			rows.append(table)
			rows.append(machine("chair",table.cell + Vector2i.DOWN,2))
		var cells: Array[Vector2i] = []
		var offset := rng.randi_range(0,12) if attempt < 8 else 0
		for i in range(13):
			cells.append(Vector2i(((i+offset)%13-6)*flip,-4))
		var side: Array[Vector2i] = []
		var interior: Array[Vector2i] = []
		for z in [-1,-2,-3]:
			for x in [-6,6]:
				side.append(Vector2i(x*flip,z))
		for z in [-2,-1,-3]:
			for x in [-4,0,4,-5,-2,2,5,-3,-1,1,3]:
				interior.append(Vector2i(x*flip,z))
		if attempt < 8:
			_shuffle_cells(side,rng)
			_shuffle_cells(interior,rng)
		cells.append_array(side)
		cells.append_array(interior)
		for key in keys:
			var added := false
			for cell in cells:
				if cell in SPAWNS: continue
				var m := machine(key,cell)
				if Map.fits(rows,m) and Map.accessible(rows + [m],SPAWNS):
					rows.append(m)
					cells.erase(cell)
					added = true
					break
			if not added: break
		if rows.size() == WALLS[plan].size() + SEATING[plan].size()*2 + keys.size():
			if lesson_dishes.is_empty():
				if not ensure_pickup(rows,SPAWNS): continue
			else:
				for z in [3,4]:
					for x in [-6,6,-5,5]:
						var decor := machine("decor",Vector2i(x,z))
						if Map.fits(rows,decor) and Map.accessible(rows+[decor],SPAWNS):
							rows.append(decor)
							return rows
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
