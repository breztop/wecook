extends Resource
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Seed := preload("res://modes/restaurant/data/restaurant_seed.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const NAMES = ["街角小店", "长街餐厅", "中庭餐厅", "双区厨房", "花园餐厅", "城市大店","意面小馆","蒸包庭院","海鲜港湾","市集卷饼铺","双锅炸物店","海港汤烤店"]
const THEMES = ["CITY", "COUNTRY", "ALPINE", "AUTUMN", "TURBO", "WITCH", "BANQUET", "ROMANTIC", "HARBOR","MARKET"]
const TITLES = ["街角", "田园", "雪山", "金秋", "工业", "魔法", "宴会", "浪漫", "海港","市集"]
const SPAWNS = [Vector2i(-1, -2), Vector2i(1, -2), Vector2i(-3, -2), Vector2i(3, -2)]
const WALLS = [
	[-5, -4, 4, 5],
	[-6, -5, -4, -3, 2, 3, 4, 5, 6],
	[-6, -5, -1, 0, 1, 5, 6],
	[-5, -4, -2, -1, 0, 1, 2, 4, 5],
	[-6, -5, -4, 0, 4, 5, 6],
	[-6, -3, 3, 6],
	[-6,-3,0,3,6],
	[-6,-4,-1,1,4,6],
	[-6,-4,-1,1,4,6],
	[-6,-4,-1,1,4,6],
	[-6,-5,-2,2,5,6],
	[-6,-4,-2,2,4,6]
]
const SEATING = [
	[-4, -3, 3, 4], [-5, -4, -3, -2], [-2, -1, 1, 2], [-5, -4, 4, 5], [-4, -3, 2, 3], [2, 3, 4, 5],
	[-5,-3,3,5],
	[-5,-2,2,5],
	[-5,-3,3,5],
	[-5,-2,2,5],
	[-5,-2,2,5],
	[-5,-3,3,5]
]

# Fixed teaching work zones, mirrored as a unit by the layout seed. The
# cookbook still decides which devices are necessary; these are only anchors.
# Each chapter introduces a spatial handoff without locking players to roles.
const LESSON_ZONES = {
	1: {"lettuce":Vector2i(-6,-3),"redfruit":Vector2i(-6,-2),"board":Vector2i(-5,-4),
		"counter":[Vector2i(-4,-4),Vector2i(-2,-1)],"rack":Vector2i(-3,-4),"sink":Vector2i(-2,-3),"trash":Vector2i(6,-4)},
	2: {"potato":Vector2i(-5,-4),"board":Vector2i(-4,-4),"fryer":Vector2i(4,-3),
		"counter":[Vector2i(0,-3),Vector2i(2,-2)],"rack":Vector2i(5,-4),"sink":Vector2i(-1,-1),"trash":Vector2i(6,-3)},
	3: {"raw":Vector2i(-4,-4),"board":Vector2i(-3,-4),"cheese":Vector2i(-2,-4),
		"grill":Vector2i(3,-3),"bun":Vector2i(4,-3),
		"counter":[Vector2i(0,-3),Vector2i(2,-1)],"rack":Vector2i(4,-2),"sink":Vector2i(-5,-1),"trash":Vector2i(6,-4)},
	4: {"catch":Vector2i(-4,-4),"board":Vector2i(-3,-4),"rice":Vector2i(2,-4),"stove":Vector2i(3,-3),"nori":Vector2i(4,-3),
		"counter":[Vector2i(-1,-3),Vector2i(0,-3)],"rack":Vector2i(-2,-4),"sink":Vector2i(-5,-1),"trash":Vector2i(-6,-3)},
	5: {"dough":[Vector2i(-3,-4),Vector2i(3,-4)],"board":[Vector2i(-4,-4),Vector2i(4,-4)],
		"cheese":[Vector2i(-2,-4),Vector2i(2,-4)],"redfruit":[Vector2i(-1,-4),Vector2i(1,-4)],
		"link":Vector2i(0,-4),"hen":Vector2i(0,-1),
		"tray":[Vector2i(-5,-4),Vector2i(5,-4)],"oven":[Vector2i(-6,-4),Vector2i(6,-4)],
		"counter":[Vector2i(-4,-2),Vector2i(4,-2)],"rack":[Vector2i(-6,-2),Vector2i(6,-2)],
		"sink":Vector2i(-3,-1),"trash":Vector2i(-6,-1)},
	6: {"noodles":Vector2i(-5,-4),"stove":Vector2i(-4,-4),"redfruit":Vector2i(2,-4),
		"raw":Vector2i(3,-4),"cap":Vector2i(6,-4),"board":Vector2i(4,-4),"grill":Vector2i(5,-4),
		"counter":[Vector2i(0,-3),Vector2i(4,-2)],"rack":Vector2i(-2,-4),"sink":Vector2i(-5,-1),"trash":Vector2i(6,-1)},
	7: {"flour":Vector2i(-6,-4),"bao_mix":Vector2i(-5,-4),"bao_proof":Vector2i(-4,-4),
		"bao_roll":Vector2i(-2,-4),"bao_form":Vector2i(-1,-4),"pork":Vector2i(2,-4),
		"board":Vector2i(3,-4),"steam":Vector2i(5,-4),"counter":[Vector2i(0,-3),Vector2i(4,-3)],
		"rack":Vector2i(6,-4),"sink":Vector2i(-5,-1),"trash":Vector2i(6,-2)},
	8: {"dirty_crab":Vector2i(-6,-4),"dirty_lobster":Vector2i(-5,-4),"rinse":Vector2i(-4,-4),"board":Vector2i(-3,-4),
		"steam":[Vector2i(3,-4),Vector2i(5,-4)],"counter":[Vector2i(0,-3),Vector2i(4,-2)],
		"rack":Vector2i(6,-4),"sink":Vector2i(-2,-1),"trash":Vector2i(6,-2)},
	9: {"rice":Vector2i(-6,-4),"stove":Vector2i(-5,-4),"wrap":Vector2i(-3,-4),
		"rack":Vector2i(-2,-4),"raw":Vector2i(2,-4),"cap":Vector2i(3,-4),"hen":Vector2i(4,-4),
		"board":Vector2i(5,-4),"grill":Vector2i(6,-4),"counter":[Vector2i(0,-3),Vector2i(4,-2)],
		"sink":Vector2i(-2,-1),"trash":Vector2i(6,-2)},
	10: {"potato":Vector2i(-6,-4),"hen":Vector2i(-2,-4),
		"board":[Vector2i(-5,-4),Vector2i(-3,-4)],"fryer":[Vector2i(4,-4),Vector2i(5,-4)],
		"counter":[Vector2i(0,-3),Vector2i(3,-1)],"rack":Vector2i(3,-4),"sink":Vector2i(-2,-1),"trash":Vector2i(6,-4)},
	11: {"dirty_clam":Vector2i(-6,-4),"rinse":Vector2i(-5,-4),"soup":Vector2i(-3,-4),
		"scallop_raw":Vector2i(2,-4),"squid_raw":Vector2i(3,-4),"board":Vector2i(4,-4),"seafood_grill":Vector2i(5,-4),
		"counter":[Vector2i(0,-3),Vector2i(4,-2)],"rack":Vector2i(0,-4),"sink":Vector2i(-2,-1),"trash":Vector2i(6,-4)}
}


static func _shell(layout: int, flip: int) -> Array:
	var rows := []
	for x in WALLS[layout]:
		rows.append(machine("window" if absi(x) == 4 else "wall",Vector2i(x * flip,0)))
	for x in SEATING[layout]:
		var table := machine("table",Vector2i(x * flip,2))
		table.detached = true
		rows.append(table)
		rows.append(machine("chair",table.cell + Vector2i.DOWN,2))
	return rows


static func _lesson_decor(rows: Array) -> void:
	for z in [3,4]:
		for x in [-6,6,-5,5]:
			var decor := machine("decor",Vector2i(x,z))
			if Map.fits(rows,decor) and Map.accessible(rows+[decor],SPAWNS):
				rows.append(decor)
				return


static func _lesson(layout: int, keys: Array, flip: int) -> Array:
	# If a future recipe changes its necessary appliances, the normal layout
	# allocator can still provide all required devices rather than drop one.
	var zone: Dictionary = LESSON_ZONES.get(layout,{})
	if zone.is_empty(): return []
	var rows := _shell(layout,flip)
	if layout == 5 and "hen" in keys:
		# Independent dining cluster for groups while the opposite cluster
		# remains useful for single diners. Always use the canonical seats.
		for x in [-4,-3]:
			var table:=machine("table",Vector2i(x*flip,2))
			table.detached=true
			rows.append(table)
			rows.append(machine("chair",table.cell+Vector2i.DOWN,2))
	var counts := {}
	for key in keys:
		if not zone.has(key): return []
		var anchor = zone[key]
		if anchor is Array:
			var index: int = counts.get(key,0)
			if index >= anchor.size(): return []
			counts[key] = index+1
			anchor = anchor[index]
		var cell := Vector2i(anchor.x*flip,anchor.y)
		# Mirror both cells, retaining the basin front orientation.
		if key == "sink" and flip == -1: cell.x -= 1
		var m := machine(key,cell)
		if cell in SPAWNS or not Map.fits(rows,m): return []
		rows.append(m)
	if not Map.accessible(rows,SPAWNS): return []
	_lesson_decor(rows)
	# The finale has a fixed takeaway counter visible during preparation.
	if layout == 5 and "hen" in keys and not ensure_pickup(rows,SPAWNS): return []
	return rows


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
	if layout == 10 and not lesson_dishes.is_empty():
		keys.append_array(["board","fryer"])
	if layout == 8 and not lesson_dishes.is_empty() and Menu.I.STEAMED_CRAB_DISH in lesson_dishes:
		keys.append("steam")
	if layout == 5 and not lesson_dishes.is_empty() and Menu.I.CHICKEN_PIZZA_DISH in lesson_dishes:
		keys.append_array(["board","tray","oven","dough","cheese","redfruit","rack"])
	if not lesson_dishes.is_empty():
		var lesson := _lesson(layout,keys,1 if rng.randi_range(0,1) else -1)
		if not lesson.is_empty(): return lesson
	# Keep the requested venue, including its walls and seats, on every attempt.
	# A few safe seeded candidate orders give variation; final two attempts use
	# known rear-first traversal in each orientation instead of changing venue.
	for attempt in 10:
		var plan = layout
		var flip = (1 if rng.randi_range(0,1) else -1) if attempt < 8 else (1 if attempt == 8 else -1)
		var rows := _shell(plan,flip)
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
				# Multi-cell stations try orientations before abandoning a location.
				for rot in ([0,1,2,3] if key == "sink" else [0]):
					var m := machine(key,cell,rot)
					if Map.fits(rows,m) and Map.accessible(rows + [m],SPAWNS):
						rows.append(m)
						for occupied in Map.blocks(m): cells.erase(occupied)
						added = true
						break
				if added: break
			if not added: break
		if rows.size() == WALLS[plan].size() + SEATING[plan].size()*2 + keys.size():
			if lesson_dishes.is_empty():
				if not ensure_pickup(rows,SPAWNS): continue
			else:
				_lesson_decor(rows)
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
