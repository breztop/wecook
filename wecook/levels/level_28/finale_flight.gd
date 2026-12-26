extends "res://kitchen/world/food_flight.gd"
# Reject launches and pickups while the scenery is changing, on host and guest.
func _active(actor: int) -> bool:
	return super._active(actor) and not world.motion.call("is_transitioning")
