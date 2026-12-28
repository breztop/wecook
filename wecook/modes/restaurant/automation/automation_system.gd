extends RefCounted
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Cook = preload("res://modes/restaurant/rules/cooking.gd")


# Read from a single state, then commit non-overlapping pairs. Even in a ring
# each item advances at most one cell in a logistics tick.
static func step(s):
	var at = Map.occupied(s.stations)
	var jobs = []
	var locked = {}
	for i in s.stations.size():
		var m = s.stations[i]
		if m.kind not in Menu.Book.AUTO:
			continue
		if m.get("cooldown", 0) > 0:
			m.cooldown -= 1
			continue
		var direction = Map.DIRECTIONS[m.rot]
		var src = i
		var dst = i
		if m.item == "":
			if m.kind not in ["grab", "portion"]:
				continue
			src = at.get(m.cell - direction, -1)
		else:
			if m.kind == "combine" and m.item not in Menu.PRICES and not Menu.parts.has(m.item):
				continue
			var turn = {"left": 1, "right": 3, "split": 1 if m.get("side", false) else 3}.get(
				m.kind, 0
			)
			dst = at.get(m.cell + Map.DIRECTIONS[(m.rot + turn) % 4], -1)
			if m.kind == "split" and (dst < 0 or not Cook.accepts(s.stations[dst], m.item)):
				dst = at.get(m.cell + Map.DIRECTIONS[(m.rot + 4 - turn) % 4], -1)
		if src < 0 or dst < 0 or src == dst or locked.has(src) or locked.has(dst):
			continue
		var a = s.stations[src]
		var b = s.stations[dst]
		var item = Cook.output(s, a, true)
		if b.get("filter", "") != "" and b.filter != item:
			continue
		if not Cook.accepts(b, item):
			continue
		locked[src] = true
		locked[dst] = true
		jobs.append([a, b, item, m])
	for job in jobs:
		Cook.extract(s, job[0])
		Cook.put(s, job[1], job[2])
		var m = job[3]
		m.cooldown = maxi(0, 3 - m.level)
		if m.kind == "split":
			m.side = not m.get("side", false)


static func tick(s, dt):
	s.clock += dt
	while s.clock >= .2:
		s.clock -= .2
		step(s)
