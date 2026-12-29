extends "res://levels/shared/chapter_deck.gd"

const State := preload("res://kitchen/rules/kitchen_state.gd")
@export var switch_id: StringName
@onready var room = get_node("../../..")

func offset(seconds: float) -> Vector3:
	if room.state == null:
		return Vector3.ZERO
	var slot: State.Slot = room.state.slots.get(switch_id)
	return travel * State.platform_fraction(slot.timer, seconds) if slot else Vector3.ZERO
