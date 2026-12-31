extends RefCounted
## Canonical kitchen snapshot fields. Mode envelopes retain layout, scoring,
## customers and lifecycle separately; item/heat/stack encoding is shared.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const SLOT_FIELDS := 5
const HAND_FIELDS := 3

static func slot_fields(slot: State.Slot, revision := 0) -> PackedInt32Array:
	return PackedInt32Array([slot.item,roundi(slot.timer*1000.0),int(slot.working),revision,slot.stack])

static func valid_slot(v: PackedInt32Array, i: int, max_stack: int) -> bool:
	return i >= 0 and i+SLOT_FIELDS <= v.size() and v[i] >= 0 and v[i] < State.ITEM_NAMES.size() \
		and v[i+2] in [0,1] and v[i+3] >= 0 and v[i+4] >= 0 and v[i+4] <= max_stack

static func apply_slot(slot: State.Slot, v: PackedInt32Array, i: int) -> void:
	slot.item = v[i] as State.Item
	slot.timer = v[i+1]/1000.0
	slot.working = bool(v[i+2])
	slot.stack = v[i+4]

static func hand_fields(s: State, actor: int) -> PackedInt32Array:
	return PackedInt32Array([s.held_item(actor),roundi(s.pot_times.get(actor,0.0)*1000.0),s.dirty_hands.get(actor,0)])

static func valid_hand(v: PackedInt32Array, i: int, max_stack: int) -> bool:
	return i >= 0 and i+HAND_FIELDS <= v.size() and v[i] >= 0 and v[i] < State.ITEM_NAMES.size() \
		and v[i+1] >= 0 and v[i+2] >= 0 and v[i+2] <= max_stack \
		and ((v[i+2] > 0) == (v[i] == State.Item.DIRTY_PLATES))

static func apply_hand(s: State, actor: int, v: PackedInt32Array, i: int) -> void:
	s.set_actor_inventory(actor,v[i] as State.Item,v[i+1]/1000.0,v[i+2])
