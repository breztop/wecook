extends RefCounted

const Layout := preload("res://ui/map_layout.gd")
var terrain := preload("res://ui/map_terrain.gd").new()
var buckets := {}
var span_groups := Layout.span_groups()
var closed: Array[int] = []
var velocity := Vector3.ZERO
var limit := Vector3.ZERO
var obstacles: Dictionary[Vector3, float] = {}


func reserve(p: Vector3, radius: float) -> void:
	p.y = 0
	obstacles[p] = radius * radius
	var bucket := Vector2i(floori(p.x / 5), floori(p.z / 5))
	if not buckets.has(bucket):
		buckets[bucket] = []
	buckets[bucket].append(p)


func clear_of_props(p: Vector3, extra := 0.0) -> bool:
	var bucket := Vector2i(floori(p.x / 5), floori(p.z / 5))
	for x in range(-1,2):
		for z in range(-1,2):
			for obstacle in buckets.get(bucket + Vector2i(x,z), []):
				if p.distance_squared_to(obstacle) < (obstacles[obstacle] if extra == 0 else pow(sqrt(obstacles[obstacle]) + extra, 2)):
					return false
	return true


func clear_at(p: Vector3, gates: int) -> bool:
	if not clear_of_props(p):
		return false
	if limit.x > 0:
		return absf(p.x) < limit.x and absf(p.z) < limit.z
	for i in closed:
		var offset := terrain.spans[i].inverse() * p
		if absf(offset.x) < 1.0 and absf(offset.z) < 8:
			return false
	if terrain.supports_car(p):
		return true
	for span in terrain.spans:
		var local := span.inverse() * p
		if absf(local.x) < 5 and absf(local.z) < 1.12:
			return true
	for g in 4:
		if gates & (1 << g):
			var d := p - Layout.middle(g)
			var axis := Layout.direction(g)
			if absf(d.dot(axis)) < 5 and absf(d.cross(axis).y) < 1.12:
				return true
	return false


func drive(p: Vector3, axis: Vector2, delta: float, gates: int) -> Vector3:
	var desired := Vector3(axis.x, 0, axis.y) * 8.5
	var rate := 85.0 if desired.is_zero_approx() else (75.0 if desired.dot(velocity) < 0 else 57.0)
	velocity = velocity.move_toward(desired, delta * rate)
	if velocity.is_zero_approx():
		return p
	if clear_at(p + velocity * delta, gates):
		return p + velocity * delta
	# Project onto the closest clear tangent at a bank or a bridge rail.
	for degrees in [15, 30, 45, 60, 75]:
		for sign_value in [-1, 1]:
			var tangent := velocity.normalized().rotated(Vector3.UP, deg_to_rad(degrees * sign_value))
			var slide := velocity.project(tangent)
			if clear_at(p + slide * delta, gates):
				velocity = slide
				return p + slide * delta
	velocity = Vector3.ZERO
	return p
