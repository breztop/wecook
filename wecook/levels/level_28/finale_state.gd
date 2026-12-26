extends "res://kitchen/rules/kitchen_state.gd"
## Level-local timed menu switch using the same order queue as level 06.
## All state carried by snapshots remains the existing state schema.
const PHASE_BOUNDARIES := [180.0, 330.0]

func _update_orders(previous := 0.0) -> void:
	# Retire the outgoing menu at each boundary. Preserve hands, stations,
	# food in flight, score and plate inventory. Work through long frames.
	var now := elapsed
	var cursor: float = previous
	for boundary: float in PHASE_BOUNDARIES:
		if cursor < boundary and now >= boundary:
			elapsed = boundary - 0.001
			super._update_orders(cursor)
			elapsed = now
			orders.clear()
			while _next_order < rules.order_schedule.size() and rules.order_schedule[_next_order].x < boundary:
				_next_order += 1
			cursor = boundary
	super._update_orders(cursor)

func _refill_orders() -> void:
	# Do not issue next-phase dishes before their scheduled release.
	pass
