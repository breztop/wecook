extends "res://kitchen/rules/kitchen_state.gd"

const DESCENT := 120.0
const LANDED := 130.0
const STEP := 1.35
const SALAD_CRATES := [&"lettuce", &"tomato", &"cucumber"]
# Keep the three former supply IDs in the sorted network station list.
const TRACKS := [
	[&"belt_4", &"belt_3", &"belt_2", &"belt_1", &"belt_7", &"fish", &"belt_8", &"belt_9",
	 &"belt_33", &"belt_34", &"belt_35", &"rice", &"belt_36", &"belt_37", &"belt_38",
	 &"belt_23", &"belt_24", &"belt_25", &"belt_26", &"belt_27"],
	[&"belt_6", &"belt_10", &"belt_11", &"belt_12", &"belt_13", &"belt_14", &"belt_15",
	 &"nori", &"belt_16", &"belt_17"],
]
const FEED := [Item.RICE, Item.EMPTY, Item.FISH, Item.EMPTY, Item.NORI, Item.EMPTY, Item.CUCUMBER, Item.EMPTY]

signal belt_changed(id: StringName)
signal cookware_exited(item: Item, heat: float)


static func on_belt(id: StringName) -> bool:
	return id in TRACKS[0] or id in TRACKS[1]


static func belt_tick(seconds: float) -> int:
	return floori((seconds - LANDED) / STEP + 0.000001) if seconds >= LANDED else -1


func advance(delta: float, held_work: Dictionary[int, StringName]) -> void:
	var before := belt_tick(elapsed)
	super.advance(delta, held_work)
	# Work backwards so a pickup leaves a moving gap. The last cell exits.
	for tick in range(before + 1, belt_tick(elapsed) + 1):
		for lane in TRACKS.size():
			var track: Array = TRACKS[lane]
			var tail := slots[track.back()]
			if tail.item == Item.DIRTY_PLATES:
				# Already counted as dirty when originally returned.
				_returns.stack += tail.stack
			elif tail.item in PLATE_ITEMS:
				_return_plate()
			elif tail.item in POTS or tail.item in SKILLETS:
				cookware_exited.emit(tail.item, tail.timer)
			# Rotate whole slots to preserve stack sizes and cooking time.
			for i in range(track.size() - 1, 0, -1):
				var src := slots[track[i - 1]]
				if src.item or slots[track[i]].item or tick == 0:
					belt_changed.emit(track[i])
				slots[track[i]] = src
			tail.reset()
			slots[track[0]] = tail
			for i in range(track.size() if tick == 0 else 1):
				slots[track[i]].item = FEED[posmod(tick - i + lane * 3, FEED.size())]
			belt_changed.emit(track[0])


func can_use(actor: int, id: StringName) -> bool:
	if id in SALAD_CRATES and elapsed >= LANDED:
		return false
	return super.can_use(actor, id)


func interact(actor: int, id: StringName) -> void:
	if id in SALAD_CRATES and elapsed >= LANDED:
		return
	super.interact(actor, id)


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
