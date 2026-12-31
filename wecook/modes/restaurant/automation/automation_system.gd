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


# Return the exact output cell direction (not the destination anchor).
# A two-cell sink may be contacted on its non-anchor tile.
static func choose_output(s,at:Dictionary,src:int,m:Dictionary,locked:Dictionary) -> Array:
	for direction in outputs(m):
		var dst:int=at.get(m.cell+direction,-1)
		if can_move(s,src,dst,locked):
			return [dst,direction]
	return []


# Read-only splitter guidance follows the same hand plan and port order.
# Actual transfers still reserve non-overlapping jobs at the authority.
static func splitter_feedback(s,index:int,at:Dictionary) -> String:
	var m:Dictionary=s.stations[index]
	if m.item=="":return "wait"
	var plan:=choose_output(s,at,index,m,{})
	if plan.is_empty():return "blocked"
	return "ready" if plan[1]==outputs(m)[0] else "fallback"


# Read from a single state, then commit non-overlapping pairs. Even in a ring
# each item advances at most one cell in a logistics tick. The commit rechecks
# the public hand plan, because multiple racks share one finite plate count.
static func step(s,runtime):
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
		var used_port:=Vector2i.ZERO
		if m.item == "":
			if m.kind not in ["grab", "portion"]:
				continue
			src = at.get(m.cell - Map.DIRECTIONS[m.rot], -1)
			if not can_move(s,src,dst,locked): continue
		else:
			if m.kind == "combine" and m.item not in Menu.PRICES:
				continue
			var plan:=choose_output(s,at,src,m,locked)
			if plan.is_empty():continue
			dst=plan[0]
			used_port=plan[1]
		locked[src] = true
		locked[dst] = true
		jobs.append([s.stations[src],s.stations[dst],m,used_port])
	for job in jobs:
		if not Cook.transfer(s,job[0],job[1],runtime):
			continue
		var m = job[2]
		m.cooldown = maxi(0, 3 - m.level)
		if m.kind == "split":
			# Choose the opposite of the port actually used, including fallback.
			m.side = job[3] == Map.DIRECTIONS[(m.rot+3)%4]


static func tick(s, dt,runtime):
	s.clock += dt
	while s.clock >= .2:
		s.clock -= .2
		step(s,runtime)


# Read-only presentation sample. Cooldown increases are written exclusively
# after a successful logistics job; a splitter's changed side additionally
# confirms a level-three job. No guessing from item changes alone.
static func visual_sample(s: Dictionary) -> Array:
	var sample := []
	for m in s.stations:
		sample.append([m.item,m.get("cooldown",0),m.get("side",false)])
	return sample


static func _arrival(s: Dictionary, before: Array, src: int, dst: int, found: Dictionary, allow_stock: bool) -> void:
	if src < 0 or dst < 0 or src == dst: return
	var a: Dictionary = s.stations[src]
	var b: Dictionary = s.stations[dst]
	if b.kind in ["rack","sink","washer","return","trash","table","rinse"] or b.get("pickup",false): return
	if b.item == "" or before[dst][0] != "": return
	var stock: bool = allow_stock and a.kind in Menu.sources and Menu.MACHINES[a.kind][1] == "CRATE" and a.kind == b.item
	var exact: bool = before[src][0] == b.item and a.item == ""
	if not stock and not exact: return
	if found.has(dst):
		# Multiple plausible origins invalidate this visual-only move.
		if found[dst] != src: found[dst] = -1
	else:
		found[dst] = src


static func confirmed_visual_transfers(s: Dictionary, before: Array) -> Dictionary:
	var found := {}
	if before.size() != s.stations.size(): return found
	var at := {}
	for i in s.stations.size():
		var m: Dictionary = s.stations[i]
		if m.kind not in Menu.Book.AUTO: continue
		var confirmed: bool = m.get("cooldown",0) > before[i][1] or (m.kind == "split" and m.get("side",false) != before[i][2])
		if not confirmed: continue
		if at.is_empty(): at=Map.occupied(s.stations)
		if before[i][0] == "" and m.item != "" and m.kind in ["grab","portion"]:
			var src: int = at.get(m.cell-Map.DIRECTIONS[m.rot],-1)
			_arrival(s,before,src,i,found,true)
		elif before[i][0] != "" and m.item == "":
			# After step() the preferred port points away from the port
			# just used. The second direction is therefore the actual one.
			var direction: Vector2i = outputs(m)[-1] if m.kind == "split" else outputs(m)[0]
			_arrival(s,before,i,at.get(m.cell+direction,-1),found,false)
	for dst in found.keys():
		if found[dst] < 0: found.erase(dst)
	return found
