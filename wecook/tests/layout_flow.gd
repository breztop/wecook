extends SceneTree

const Catalog := preload("res://levels/catalog.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const PITCH := 1.18
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var stop := Catalog.NAMES.size()
	if OS.get_cmdline_user_args():
		stop = OS.get_cmdline_user_args()[0].to_int()
	for index in stop:
		var scene := load(Catalog.folder(index)+"kitchen.tscn") as PackedScene
		var room := scene.instantiate() as Kitchen
		root.add_child(room)
		room.start_shift(true)
		var rules := room.state.rules
		var maximum := 0
		for i in rules.order_schedule.size():
			var ticket := rules.order_schedule[i]
			maximum += rules.award(rules.recipes[ticket.y].points,i)
		print("%02d  duo 2 stars %d / %d" % [index+1,rules.star_scores.y,maximum])
		check(maximum >= rules.star_scores.y,"two stars exceed the full chain")
		var reached := {}
		var riders := {}
		for t in [0, 3, 4, 6, 8, 9, 12, 16, 125, 238]:
			if room.motion:
				room.motion.seek(t)
			else:
				if t != 0:
					break
			var starts: Array[Vector3] = []
			for actor in [1,2]:
				var p: Vector3 = room.spawns[actor].position
				var deck = room.spawn_decks.get(actor)
				if deck:
					p += deck.position-deck.home
				check(room.flight._clear(p),"%d occupied spawn %d at %d" % [index+1,actor,t])
				starts.append(p)
			for deck in riders:
				for local in riders[deck]:
					starts.append(deck.position + local)
			_trace(room,starts,reached,riders)
		for key in room.stations:
			if room.stations[key].kind != Kitchen.State.Kind.COUNTER:
				check(reached.has(key),"%d no approach from either cook to %s" % [index+1,key])
		room.free()
	print("layout checks: %d failures" % failures)
	quit(int(failures>0))


# Flood-fill walkable tile centres. Count only approaches connected to a
# spawn in that pose. Portals join their actual endpoints, never a void.
func _trace(room: Kitchen, starts: Array[Vector3], reached: Dictionary, riders: Dictionary) -> void:
	var portals := {}
	if room.motion:
		for i in room.motion.portal_count():
			portals[cell(room.motion.portals[i])] = cell(room.motion.portals[i^1])
	var queue: Array[Vector2i] = []
	var seen := {}
	for point in starts:
		queue.append(cell(point))
	var origin := Vector2.ZERO
	while queue:
		var key := queue.pop_back() as Vector2i
		if seen.has(key):
			continue
		seen[key] = true
		var pos := (Vector2(key)*0.5 + origin)*PITCH
		if absf(pos.x)>room.bounds.x-0.25 or absf(pos.y)>room.bounds.y-0.25:
			continue
		var at := Vector3(pos.x,0,pos.y)
		if not room.flight._clear(at):
			continue
		if room.motion:
			var deck := room.motion.support(at)
			if deck and not deck.travel.is_zero_approx():
				if not riders.has(deck):
					riders[deck] = {}
				riders[deck][at-deck.position] = true
		if key in portals:
			queue.append(portals[key])
		for id in room.stations:
			if not reached.has(id) and room.stations[id].horizontal_offset(at).length() <= room.REACH:
				reached[id] = true
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			queue.append(key+step)


func cell(p: Vector3) -> Vector2i:
	return Vector2i((Vector2(p.x,p.z)*2/PITCH).round())


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures+=1
		push_error(reason)
