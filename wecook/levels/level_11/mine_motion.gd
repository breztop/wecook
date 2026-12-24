extends "res://kitchen/world/room_motion.gd"

@onready var carts := [$WestCart, $EastCart]


func support(point: Vector3) -> Piece:
	# Keep thrown food out of the moving cargo.
	for cart in carts:
		var cargo: Vector3 = cart.position + Vector3.RIGHT * cart.cargo_x
		if absf(point.x - cargo.x) < 0.62 and absf(point.z - cargo.z) < 0.62:
			return null
	return super.support(point)


func carry(cook: CharacterBody3D, before: Vector3, delta: float, can_fall := false) -> bool:
	for cart in carts:
		var step: float = cart.home.x + cart.offset(clock + delta).x - cart.position.x
		if is_zero_approx(step) or absf(cook.position.z - cart.position.z) >= 0.86:
			continue
		# Push the cook ahead of the leading face until they step aside or fall.
		var direction := signf(step)
		var front: float = cart.position.x + direction * (cart.length * 0.59 + 0.29)
		var gap := (cook.position.x - front) * direction
		if gap >= -0.29 and gap < absf(step):
			cook.move_and_collide(Vector3.RIGHT * direction * (absf(step) - gap))
	return super.carry(cook, before, delta, can_fall)
