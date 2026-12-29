extends "res://levels/shared/shift_motion.gd"

const Lane := preload("res://levels/level_19/traffic_lane.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
var lanes: Array[Node3D] = []


func bind(stations: Dictionary) -> void:
	for child in get_children():
		if child is Lane:
			lanes.append(child)
	super.bind(stations)


func _hit(before: Vector3, after: Vector3, next_clock: float) -> bool:
	for lane in lanes:
		if lane.hits(before,after,clock,next_clock):
			return true
	return false


func carry(cook: CharacterBody3D, before: Vector3, delta: float, can_fall := false) -> bool:
	if super.carry(cook,before,delta,can_fall):
		return true
	# Kitchen.drive_actor already handles loss of food, recovery and FALL cue.
	# Replicas only render/predict; the host alone decides whether a car hit.
	return not room.flight.replica and _hit(before,cook.position,clock+delta)


func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	# Also hit an idle authoritative chef, even when a remote input tick is
	# missing. Reuse the same death and respawn path as Kitchen.drive_actor.
	if not replica and not room.flight.replica:
		for actor in room.actor_ids:
			if room.fallen(actor):
				continue
			var at: Vector3 = room.cooks[actor].position
			if _hit(at,at,seconds):
				room.state.lose_food(actor)
				room.set_recovery(actor,room.state.rules.respawn_seconds)
				room.mark(actor,Kitchen.Cue.FALL)
	super.advance(food,seconds,free,replica)
