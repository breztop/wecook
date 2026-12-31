extends Node3D

const Pass := preload("res://kitchen/rules/food_pass.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const Shadow := preload("res://kitchen/world/contact_shadow.gd")
const PICKUP := 0.82
# Compat27: unit-length aim is ordinary; length .26–.74 encodes ±.8m.
# These are input metadata only; range and actual placement stay authoritative.
const FINE_LIMIT := .80
const FINE_CENTRE := .50
const FINE_SCALE := .30

signal landed(station: StringName)
signal splashed(at: Vector3)
signal caught(actor: int)
signal thrown(actor: int)
signal picked(actor: int)

var food := Pass.new()
var replica := false
var visual_age := {}
# Presentation only. Advancing these clocks never changes inventory or landing.
var visual_offset: Dictionary = {}
var visual_last: Dictionary = {}
var aim_axes := {1: Vector2.ZERO, 2: Vector2.ZERO}
var views := {}
var dots := {}
var aiming := {1: false, 2: false}
var water_risk := {1: false, 2: false}
@onready var world := get_parent()
@onready var edge := Vector3(world.bounds.x-0.32,0,world.bounds.y-0.32)


func _process(delta: float) -> void:
	if world.shift_paused or food.parcels.is_empty():
		return
	for id in food.parcels:
		var age: float = food.parcels[id].age
		if replica:
			var shown := float(visual_age.get(id, age))
			# The 15Hz authoritative snapshots are not animation frames.
			visual_age[id] = minf(Pass.TIME, minf(age + .20, shown + delta * (1.3 if age > shown + .05 else 1.0)))
		visual_offset[id] = Vector3(visual_offset.get(id, Vector3.ZERO)).lerp(Vector3.ZERO, 1.0 - exp(-22.0 * delta))
	render()


func reset() -> void:
	visual_age.clear()
	visual_offset.clear()
	visual_last.clear()
	aim_axes = {1: Vector2.ZERO, 2: Vector2.ZERO}
	food = Pass.new()
	aiming = {1: false, 2: false}
	water_risk = {1:false,2:false}
	for child in get_children():
		child.queue_free()
	views.clear()
	dots.clear()


# Test the oriented physical tabletop footprint, not a constant-width corridor.
func _hits_station(station, start: Vector3, direction: Vector3, distance: float) -> bool:
	var local_start: Vector3 = station.to_local(start)
	var ray: Vector3 = station.global_basis.inverse() * direction
	var half: Vector2 = station.reach_size * 0.5 + Vector2.ONE * .08
	var near := 0.0
	var far := distance
	for axis in [0, 2]:
		var extent: float = half.x if axis == 0 else half.y
		if absf(ray[axis]) < .00001:
			if absf(local_start[axis]) > extent:
				return false
			continue
		var a := (-extent - local_start[axis]) / ray[axis]
		var b := (extent - local_start[axis]) / ray[axis]
		near = maxf(near, minf(a, b))
		far = minf(far, maxf(a, b))
		if near > far:
			return false
	return far > .32


# The same landing decision is used for aim, in-flight retarget and commit.
# Modes may reject their genuinely special station types without replacing
# the inventory or the flight simulation.
func _accepts_station(id:StringName,item:State.Item)->bool:
	return world.state.slots.has(id) and world.state.accepts(id,item)


func _path(actor: int, direction: Vector3, bias := 0.0, fine := false) -> Pass.Parcel:
	var cook = world.cooks[actor]
	var start := Vector3(cook.position.x, 0, cook.position.z)
	var parcel := Pass.Parcel.new()
	parcel.owner = actor
	parcel.throw_start = start
	parcel.item = world.state.held_item(actor)
	# The real hand is ahead of the avatar centre; preserve the protocol's
	# canonical release height, but align the horizontal launch with that hand.
	var hand: Vector3 = cook.hand_view.global_position - cook.global_position
	var release := clampf(hand.slide(Vector3.UP).length(), .32, .76)
	parcel.origin = start + Vector3.UP * Pass.RELEASE_HEIGHT + direction * release
	# Existing snapshot bounds permit only 0.32m beyond the room.
	parcel.origin.x = clampf(parcel.origin.x, -world.bounds.x - .32, world.bounds.x + .32)
	parcel.origin.z = clampf(parcel.origin.z, -world.bounds.y - .32, world.bounds.y + .32)
	if world.motion:
		parcel.origin.y += world.motion.height(start)
	var distance := Pass.RANGE
	if world.motion:
		distance = world.motion.throw_distance(start, direction, distance)
	for axis in [0, 2]:
		if absf(direction[axis]) > 0.001:
			distance = minf(distance, (edge[axis] * signf(direction[axis]) - start[axis]) / direction[axis])
	distance = maxf(0.0, distance)
	var best := INF
	for id in world.stations:
		if not _accepts_station(id, parcel.item):
			continue
		var station = world.stations[id]
		var anchor: Vector3 = station.item_view.global_position
		var offset := (anchor - start).slide(Vector3.UP)
		var along := offset.dot(direction)
		if along <= .68 or along > distance or offset.length() > Pass.RANGE:
			continue
		if not _hits_station(station, start, direction, distance):
			continue
		var rank := (offset - direction * along).length() + .075 * along
		if rank < best or (is_equal_approx(rank, best) and String(id) < String(parcel.station)):
			best = rank
			parcel.station = id
			parcel.target = anchor
	if parcel.station == &"":
		parcel.target = start + direction * distance
		if not world.motion or not world.motion.water_gaps:
			var floor_target := _floor(parcel.target, start, direction)
			parcel.valid = floor_target != Vector3.INF
			if parcel.valid:
				parcel.target = floor_target
	if fine and parcel.valid:
		# Refine the same landing shown by ordinary aim. A blocked floor
		# can already have shifted it, so use its actual target.
		var nominal := (parcel.target - start).slide(Vector3.UP).dot(direction)
		var desired := clampf(nominal + clampf(bias, -FINE_LIMIT, FINE_LIMIT), minf(.68, distance), distance)
		if absf(desired - nominal) > .20 or (parcel.station == &"" and absf(desired - nominal) > .001):
			var candidate := start + direction * desired
			if not world.motion or not world.motion.water_gaps:
				# If an obstacle blocks all points in the fine-adjustment window,
				# retain ordinary aim instead of snapping outside the window.
				candidate = _floor(candidate, start, direction, null, nominal)
			if candidate != Vector3.INF:
				parcel.station = &""
				parcel.target = candidate
	return parcel


func _clear(at: Vector3, ignore: Pass.Parcel = null) -> bool:
	if world.motion and not world.motion.support(at):
		return false
	for station in world.stations.values():
		if station.horizontal_offset(at).length() < 0.32:
			return false
	for obstacle in world.get_node("World/Stations").get_children():
		if obstacle.is_in_group("food_blocker"):
			var offset: Vector3 = obstacle.to_local(at)
			if absf(offset.x) < .91 and absf(offset.z) < .91:
				return false
	return _parcel_clear(at, ignore)


func _parcel_clear(at: Vector3, ignore: Pass.Parcel) -> bool:
	for parcel in food.parcels.values():
		if parcel != ignore and parcel.age >= Pass.TIME and parcel.target.distance_to(at) < 0.42:
			return false
	return true


# Resolve to a nearby reachable floor within the original 4.5m throw range.
# Try around the endpoint first, then walk the original ray back toward the cook.
func _floor(at: Vector3, start: Vector3 = Vector3.INF, direction: Vector3 = Vector3.RIGHT, ignore: Pass.Parcel = null, fine_nominal := INF) -> Vector3:
	var base := at.clamp(-edge, edge)
	if start == Vector3.INF:
		start = base
	if direction.is_zero_approx():
		direction = Vector3.RIGHT
	if _safe_endpoint(base, start, ignore, fine_nominal, direction):
		return base
	for ring in range(1, 7):
		for i in 12:
			var p := (base + direction.rotated(Vector3.UP, PI + i * TAU / 12) * ring * .24).clamp(-edge, edge)
			if _safe_endpoint(p, start, ignore, fine_nominal, direction):
				return p
	var span := (base - start).slide(Vector3.UP).length()
	for i in range(1, ceili(span / .24) + 1):
		var p := base.move_toward(start, i * .24).clamp(-edge, edge)
		if _safe_endpoint(p, start, ignore, fine_nominal, direction):
			return p
	return Vector3.INF


func _safe_endpoint(at: Vector3, start: Vector3, ignore: Pass.Parcel, fine_nominal := INF, heading := Vector3.ZERO) -> bool:
	var delta := (at - start).slide(Vector3.UP)
	if not is_inf(fine_nominal) and absf(delta.dot(heading) - fine_nominal) > FINE_LIMIT + .002:
		return false
	var allowed := Pass.RANGE
	if world.motion and not delta.is_zero_approx():
		# Preserve explicit level-specific restrictions and bridge exceptions.
		allowed = world.motion.throw_distance(start, delta.normalized(), allowed)
	return delta.length() <= allowed + .001 and _clear(at, ignore)


# Direction and a small signed landing-distance adjustment fit the existing
# quantized axis fields. Current clients use a unit vector normally.
func encode_fine_axis(actor: int, heading: Vector2, requested_distance: float) -> Vector2:
	if heading.is_zero_approx():
		return Vector2.ZERO
	var direction := Vector3(heading.x,0,heading.y).normalized()
	var nominal := _path(actor, direction)
	var start: Vector3 = world.cooks[actor].global_position
	var distance := (nominal.target - start).slide(Vector3.UP).dot(direction)
	var bias := clampf(requested_distance - distance, -FINE_LIMIT, FINE_LIMIT)
	return heading.normalized() * (FINE_CENTRE + FINE_SCALE * bias)


func aim_path(actor: int, axis: Vector2) -> Pass.Parcel:
	var direction: Vector3 = world.cooks[actor].facing if axis.is_zero_approx() else Vector3(axis.x,0,axis.y).normalized()
	var fine := axis.length() >= .20 and axis.length() < .90
	var bias := clampf((axis.length() - FINE_CENTRE) / FINE_SCALE, -FINE_LIMIT, FINE_LIMIT) if fine else 0.0
	return _path(actor, direction, bias, fine)


func launch(actor: int, axis: Vector2) -> bool:
	if not _active(actor):
		return false
	var cook = world.cooks[actor]
	var direction: Vector3 = cook.facing if axis.is_zero_approx() else Vector3(axis.x, 0, axis.y).normalized()
	var parcel := aim_path(actor, axis)
	if not food.launch(world.state, parcel):
		return false
	thrown.emit(actor)
	cook.face(direction)
	cook.reach()
	return true


func _active(actor: int) -> bool:
	return actor in world.actor_ids and not world.fallen(actor) and not world.shift_paused and world.state.phase == State.Phase.RUNNING and world.cooks[actor].dash_left <= 0


func nearby(actor: int) -> int:
	if not _active(actor) or world.state.held_item(actor) != State.Item.EMPTY:
		return 0
	var best := PICKUP
	var choice := 0
	for id in food.parcels:
		var parcel := food.parcels[id]
		if parcel.age < Pass.TIME:
			continue
		var dist: float = world.cooks[actor].position.distance_to(parcel.target)
		if dist < best:
			best = dist
			choice = id
	return choice


func pick(actor: int, id: int) -> bool:
	if id <= 0 or nearby(actor) != id:
		return false
	picked.emit(actor)
	world.cooks[actor].reach()
	return food.collect(world.state, actor, id)


func advance(delta: float, holds: Dictionary) -> void:
	for id: int in food.parcels.keys():
		var parcel := food.parcels[id]
		if parcel.age >= Pass.TIME:
			parcel.grounded += delta
			if parcel.grounded >= world.state.rules.floor_lifetime and not parcel.cookware():
				food.parcels.erase(id)
			continue
		if parcel.station != &"":
			if world.motion:
				parcel.target = world.stations[parcel.station].item_view.global_position
			if not _accepts_station(parcel.station, parcel.item):
				var origin := parcel.origin.slide(Vector3.UP)
				var direction := (parcel.target - origin).slide(Vector3.UP).normalized()
				var start := parcel.throw_start if parcel.throw_start != Vector3.INF else origin - direction * .60
				var fallback := _floor(parcel.target, start, direction, parcel)
				if fallback != Vector3.INF:
					parcel.station = &""
					parcel.target = fallback
					# Visual correction starts at the frame before retargeting.
					if visual_last.has(id):
						visual_offset[id] = Vector3(visual_last[id]) - parcel.point(parcel.age / Pass.TIME)
		var t := minf(1.0, (parcel.age + delta) / Pass.TIME)
		var pos := parcel.point(t)
		var receiver := 0
		for other: int in world.actor_ids:
			if other != parcel.owner and not world.fallen(other) and not holds.has(other) and world.cooks[other].position.distance_to(pos.slide(Vector3.UP)) < 0.60:
				if food.collect(world.state, other, id):
					world.cooks[other].reach()
					caught.emit(other)
					receiver = other
					break
		if receiver != 0:
			continue
		if t >= 1:
			if parcel.station!=&"" and _accepts_station(parcel.station,parcel.item) and food.place(world.state,id):
				landed.emit(parcel.station)
				continue
			if world.motion and world.motion.water_gaps and not world.motion.support(parcel.target):
				food.parcels.erase(id)
				splashed.emit(parcel.target)
				continue
			var origin := parcel.origin.slide(Vector3.UP)
			var direction := (parcel.target - origin).slide(Vector3.UP).normalized()
			var source := parcel.throw_start if parcel.throw_start != Vector3.INF else origin - direction * .60
			var fallback := _floor(parcel.target, source, direction, parcel)
			if fallback == Vector3.INF:
				# A completely blocked floor: return to the thrower if still empty.
				if food.collect(world.state, parcel.owner, id):
					continue
				# Preserve the ingredient rather than erase it or search the entire
				# map. The original release area was a valid standing point.
				fallback = source.clamp(-edge, edge)
				if world.motion and not world.motion.support(fallback):
					food.parcels.erase(id)
					splashed.emit(parcel.target)
					continue
			parcel.station = &""
			parcel.target = fallback
			if visual_last.has(id):
				visual_offset[id] = Vector3(visual_last[id]) - fallback
			landed.emit(&"")
		parcel.age = t * Pass.TIME


func render() -> void:
	for id in views.keys():
		if not food.parcels.has(id):
			views[id].queue_free()
			views.erase(id)
			visual_age.erase(id)
			visual_offset.erase(id)
			visual_last.erase(id)
	for id in food.parcels:
		var parcel := food.parcels[id]
		if not views.has(id):
			var node := Node3D.new()
			add_child(node)
			var item := ItemView.new()
			item.portion_scenes = world.portion_scenes
			node.add_child(item)
			item.show_item(parcel.item)
			node.add_child(Shadow.new(0.57, 0.51))
			views[id] = node
		if replica and not visual_age.has(id):
			visual_age[id] = parcel.age
		var t := clampf(float(visual_age.get(id, parcel.age)) / Pass.TIME, 0.0, 1.0)
		var pos := parcel.point(t)
		if replica and parcel.station != &"" and world.stations.has(parcel.station):
			# Use the current interpolated platform anchor, without changing the
			# authoritative parcel target/collision decoded from the packet.
			var live: Vector3 = world.stations[parcel.station].item_view.global_position
			pos += (live - parcel.target) * t
		if replica and parcel.age >= Pass.TIME and visual_last.has(id):
			var dt := Vector3(visual_last[id]) - pos
			if dt.length() > .22 and dt.length() < 2.0 and Vector3(visual_offset.get(id, Vector3.ZERO)).length() < .02:
				visual_offset[id] = dt
		pos += Vector3(visual_offset.get(id, Vector3.ZERO))
		visual_last[id] = pos
		var view: Node3D = views[id]
		view.position = pos.slide(Vector3.UP)
		if world.motion and t>=1.0:
			view.position.y = world.motion.height(view.position)
		view.get_child(0).position.y = pos.y
		view.get_child(0).rotation.z = TAU * t
	for actor: int in world.actor_ids:
		water_risk[actor]=false
		var held: int = world.state.held_item(actor)
		var show_arc: bool = aiming.get(actor,false) and _active(actor) and (held in State.RAW or held in State.CHOPPED)
		if not dots.has(actor) and show_arc:
			_make_dots(actor)
		if dots.has(actor):
			dots[actor].visible = show_arc
		if show_arc:
			var axis: Vector2 = aim_axes[actor]
			var parcel := aim_path(actor, axis)
			var catchable := false
			for other: int in world.actor_ids:
				if other == actor or world.fallen(other) or world.state.held_item(other) != State.Item.EMPTY or _working(other):
					continue
				var teammate: Vector3 = world.cooks[other].position.slide(Vector3.UP)
				var near := Geometry3D.get_closest_point_to_segment(teammate, parcel.origin.slide(Vector3.UP), parcel.target.slide(Vector3.UP))
				catchable = catchable or teammate.distance_to(near) < 0.60
			dots[actor].visible = parcel.valid
			var ring: MeshInstance3D = dots[actor].get_child(9)
			# River risk is predictive presentation only; original flight and
			# catch tests remain authoritative. Red wins over a possible catch.
			var risk: bool = world.motion != null and world.motion.landing_risk(parcel.target,parcel.station)
			water_risk[actor]=risk
			ring.material_override.albedo_color = Color("#ff6659") if risk else Color("#65ffba") if catchable else Color("#fff783")
			ring.scale = Vector3.ONE * (0.46 if catchable else 0.32)
			for i in 10:
				dots[actor].get_child(i).position = parcel.point((i + 1) * 0.1) + Vector3.UP * 0.05


func _working(actor: int) -> bool:
	return bool(world.workers & actor)


func _make_dots(actor: int) -> void:
	var root := Node3D.new()
	dots[actor] = root
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#fff783") if actor == 1 else Color("#98efff")
	for i in 10:
		var dot := MeshInstance3D.new()
		dot.mesh = TorusMesh.new() if i == 9 else SphereMesh.new()
		dot.scale = Vector3.ONE * (0.31 if i == 9 else 0.091)
		dot.material_override = mat.duplicate() if i == 9 else mat
		root.add_child(dot)
