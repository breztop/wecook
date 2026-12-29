extends RefCounted
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Cook = preload("res://modes/restaurant/rules/cooking.gd")


# A single direction definition is used for transfers and visible arrows.
# Splitters alternate their preferred port, but can use the other available one.
static func outputs(m: Dictionary) -> Array[Vector2i]:
	var turn := 0
	match m.kind:
		"left": turn = 1
		"right": turn = 3
		"split":
			turn = 1 if m.get("side",false) else 3
			return [Map.DIRECTIONS[(m.rot+turn)%4],Map.DIRECTIONS[(m.rot+4-turn)%4]]
	return [Map.DIRECTIONS[(m.rot+turn)%4]]


static func can_move(s, src: int, dst: int, locked: Dictionary) -> bool:
	return src >= 0 and dst >= 0 and src != dst and not locked.has(src) and not locked.has(dst) and not Cook.transfer_plan(s,s.stations[src],s.stations[dst]).is_empty()


# Read from a single state, then commit non-overlapping pairs. Even in a ring
# each item advances at most one cell in a logistics tick. The commit rechecks
# the public hand plan, because multiple racks share one finite plate count.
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
		var src: int = i
		var dst: int = i
		if m.item == "":
			if m.kind not in ["grab", "portion"]:
				continue
			src = at.get(m.cell - Map.DIRECTIONS[m.rot], -1)
			if not can_move(s,src,dst,locked): continue
		else:
			if m.kind == "combine" and m.item not in Menu.PRICES:
				continue
			dst = -1
			for direction in outputs(m):
				var candidate: int = at.get(m.cell+direction,-1)
				if can_move(s,src,candidate,locked):
					dst = candidate
					break
			if dst < 0: continue
		locked[src] = true
		locked[dst] = true
		jobs.append([s.stations[src],s.stations[dst],m])
	for job in jobs:
		if not Cook.transfer(s,job[0],job[1]):
			continue
		var m = job[2]
		m.cooldown = maxi(0, 3 - m.level)
		if m.kind == "split":
			# Choose the opposite of the port actually used, including fallback.
			m.side = job[1].cell - m.cell == Map.DIRECTIONS[(m.rot+3)%4]


static func tick(s, dt):
	s.clock += dt
	while s.clock >= .2:
		s.clock -= .2
		step(s)
