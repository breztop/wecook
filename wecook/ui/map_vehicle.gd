extends RefCounted

const Layout := preload("res://ui/map_layout.gd")
var terrain := preload("res://ui/map_terrain.gd").new()
var velocity := Vector3.ZERO
var obstacles: Dictionary[Vector3, float] = {}


func reserve(p: Vector3, radius: float) -> void:
	obstacles[Vector3(p.x, 0, p.z)] = radius * radius


func clear_of_props(p: Vector3, extra := 0.0) -> bool:
	for obstacle in obstacles:
		if (
			p.distance_squared_to(obstacle)
			< (obstacles[obstacle] if extra == 0 else pow(sqrt(obstacles[obstacle]) + extra, 2))
		):
			return false
	return true


func clear_at(p: Vector3, gates: int) -> bool:
	if not clear_of_props(p):
		return false
	if terrain.supports_car(p):
		return true
	for g in 4:
		if gates & (1 << g):
			var d := p - Layout.middle(g)
			var axis := Layout.direction(g)
			if absf(d.dot(axis)) < 5 and absf(d.cross(axis).y) < 1.12:
				return true
	return false


func drive(p: Vector3, axis: Vector2, delta: float, gates: int) -> Vector3:
	velocity = velocity.move_toward(Vector3(axis.x, 0, axis.y) * 7.5, delta * 28)
	for component in [0, 2]:
		var next := p
		next[component] += velocity[component] * delta
		if clear_at(next, gates):
			p = next
		else:
			velocity[component] = 0
	return p
