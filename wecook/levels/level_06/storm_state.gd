extends "res://kitchen/rules/kitchen_state.gd"

const DESCENT := 120.0
const LANDED := 130.0


# Service in the balloon ends independently of the number of salads delivered.
# Count expired salads through 120s, then retire the tickets still on screen.
func _update_orders(previous := 0.0) -> void:
	if previous < DESCENT and elapsed >= DESCENT:
		var now := elapsed
		elapsed = DESCENT
		super._update_orders(previous)
		elapsed = now
		orders.clear()
		while _next_order < rules.order_schedule.size() and rules.order_schedule[_next_order].x < LANDED:
			_next_order += 1
		previous = DESCENT
	if elapsed < DESCENT or elapsed >= LANDED:
		super._update_orders(previous)


func _refill_orders() -> void:
	# Issuing the next recipe early could request sushi while still airborne.
	pass


func _finish_shift() -> void:
	if elapsed >= rules.duration:
		super._finish_shift()


func _fill_racks() -> void:
	# The street drain counts toward the HUD inventory but never receives
	# starting dishes. All three start on the rack in the balloon.
	var second := slots.get(&"street_drain") as Slot
	if second:
		_racks.erase(second)
	super._fill_racks()
	if second:
		_racks.append(second)


func _advance_station(slot: Slot, step: float) -> void:
	# Each sink delivers to its own adjacent draining board.
	if slot.kind == Kind.SINK and slot == slots[&"street_sink"]:
		_drain = slots[&"street_drain"]
		super._advance_station(slot, step)
		_drain = slots[&"drain"]
	else:
		super._advance_station(slot, step)
