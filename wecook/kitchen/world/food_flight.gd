extends Node3D

const Pass := preload("res://kitchen/rules/food_pass.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const Shadow := preload("res://kitchen/world/contact_shadow.gd")
const PICKUP := 0.82

signal landed(station: StringName)
signal splashed(at: Vector3)
signal caught(actor: int)
signal thrown(actor: int)
signal picked(actor: int)

var food := Pass.new()
var replica := false
var visual_age := {}
var views := {}
var dots := {}
var aiming := {1: false, 2: false}
@onready var world := get_parent()
@onready var edge := Vector3(world.bounds.x-0.32,0,world.bounds.y-0.32)


func _process(delta: float) -> void:
	if replica and not world.shift_paused and not food.parcels.is_empty():
		for id in food.parcels:
			var age := food.parcels[id].age
			visual_age[id] = minf(age, float(visual_age.get(id, age)) + delta)
		render()


func reset() -> void:
	visual_age.clear()
	food = Pass.new()
	aiming = {1: false, 2: false}
	for child in get_children():
		child.queue_free()
	views.clear()
	dots.clear()


func _path(actor: int, direction: Vector3) -> Pass.Parcel:
	var cook = world.cooks[actor]
	var start := Vector3(cook.position.x, 0, cook.position.z)
	var parcel := Pass.Parcel.new()
	parcel.owner = actor
	parcel.origin = start + Vector3.UP * Pass.RELEASE_HEIGHT + direction * 0.32
	if world.motion:
		parcel.origin.y += world.motion.height(start)
	var distance := Pass.RANGE
	if world.motion:
		distance = world.motion.throw_distance(start, direction, distance)
	for axis in [0, 2]:
		if absf(direction[axis]) > 0.001:
			distance = minf(distance, (edge[axis] * signf(direction[axis]) - start[axis]) / direction[axis])
	for id in world.stations:
		if not world.state.accepts(id, world.state.held_item(actor)):
			continue
		var offset: Vector3 = (world.stations[id].position - start).slide(Vector3.UP)
		var along := offset.dot(direction)
		if along > 0.68 and along <= distance and offset.length() <= Pass.RANGE and (offset - direction * along).length() < 0.62:
			distance = along
			parcel.station = id
	if parcel.station != &"":
		parcel.target = world.stations[parcel.station].item_view.global_position
	elif world.motion and world.motion.water_gaps:
		# Keep the real endpoint. A raft can move under it during the flight.
		parcel.target = start + direction * distance
	else:
		parcel.target = _floor(start + direction * distance)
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
	for parcel in food.parcels.values():
		if parcel != ignore and parcel.age >= Pass.TIME and parcel.target.distance_to(at) < 0.42:
			return false
	return true


func _floor(at: Vector3) -> Vector3:
	var base := at.clamp(-edge, edge)
	if _clear(base):
		return base
	# Search outwards on the connected walkable floor of both kitchens.
	for ring in range(1, 40):
		for i in 16:
			var p := (base + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16) * ring * 0.24).clamp(-edge, edge)
			if _clear(p):
				return p
	return world.spawns[1].position


func launch(actor: int, axis: Vector2) -> bool:
	if not _active(actor):
		return false
	var cook = world.cooks[actor]
	var direction: Vector3 = cook.facing if axis.is_zero_approx() else Vector3(axis.x, 0, axis.y).normalized()
	if not food.launch(world.state, _path(actor, direction)):
		return false
	thrown.emit(actor)
	cook.face(direction)
	cook.reach()
	return true


func _active(actor: int) -> bool:
	return not world.fallen(actor) and actor in world.actor_ids and not world.shift_paused and world.state.phase == State.Phase.RUNNING and world.cooks[actor].dash_left <= 0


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
		if parcel.station != &"" and world.motion:
			parcel.target = world.stations[parcel.station].item_view.global_position
		var t := minf(1.0, (parcel.age + delta) / Pass.TIME)
		var pos := parcel.point(t)
		var other := 3 - parcel.owner
		if not world.fallen(other) and other in world.actor_ids and not holds.has(other) and world.cooks[other].position.distance_to(pos.slide(Vector3.UP)) < 0.60:
			if food.collect(world.state, other, id):
				world.cooks[other].reach()
				caught.emit(other)
				continue
		if t >= 1:
			if food.place(world.state, id):
				landed.emit(parcel.station)
				continue
			if world.motion and world.motion.water_gaps and not world.motion.support(parcel.target):
				food.parcels.erase(id)
				splashed.emit(parcel.target)
				continue
			parcel.station = &""
			parcel.target = _floor(parcel.target)
			landed.emit(&"")
		parcel.age = t * Pass.TIME


func render() -> void:
	for id in views.keys():
		if not food.parcels.has(id):
			views[id].queue_free()
			views.erase(id)
			visual_age.erase(id)
	for id in food.parcels:
		var parcel := food.parcels[id]
		if not views.has(id):
			var node := Node3D.new()
			add_child(node)
			var item := ItemView.new()
			node.add_child(item)
			item.show_item(parcel.item)
			node.add_child(Shadow.new(0.57, 0.51))
			views[id] = node
		if replica and not visual_age.has(id):
			visual_age[id] = parcel.age
		var t := float(visual_age.get(id, parcel.age)) / Pass.TIME
		var pos := parcel.point(t)
		var view: Node3D = views[id]
		view.position = pos.slide(Vector3.UP)
		if world.motion and t>=1.0:
			view.position.y = world.motion.height(view.position)
		view.get_child(0).position.y = pos.y
		view.get_child(0).rotation.z = TAU * t
	for actor: int in [1, 2]:
		var held: int = world.state.held_item(actor)
		var show_arc: bool = aiming[actor] and _active(actor) and (held in State.RAW or held in State.CHOPPED)
		if not dots.has(actor) and show_arc:
			_make_dots(actor)
		if dots.has(actor):
			dots[actor].visible = show_arc
		if show_arc:
			var parcel := _path(actor, world.cooks[actor].facing)
			var other := 3 - actor
			var catchable := false
			if not world.fallen(other) and other in world.actor_ids and world.state.held_item(other) == State.Item.EMPTY and not (world.workers & other):
				var teammate: Vector3 = world.cooks[other].position.slide(Vector3.UP)
				var near := Geometry3D.get_closest_point_to_segment(teammate, parcel.origin.slide(Vector3.UP), parcel.target.slide(Vector3.UP))
				catchable = teammate.distance_to(near) < 0.60
			var ring: MeshInstance3D = dots[actor].get_child(9)
			ring.material_override.albedo_color = Color("#65ffba") if catchable else Color("#fff783")
			ring.scale = Vector3.ONE * (0.46 if catchable else 0.32)
			for i in 10:
				dots[actor].get_child(i).position = parcel.point((i + 1) * 0.1) + Vector3.UP * 0.05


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
