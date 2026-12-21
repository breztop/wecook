extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const LIMIT := 16
const RANGE := 4.5
const TIME := 0.45


class Parcel:
	var item: int
	var owner: int
	var origin: Vector3
	var target: Vector3
	var station: StringName = &""
	var age := 0.0

	func point(t: float) -> Vector3:
		return origin.lerp(target, t) + Vector3.UP * (4.8 * t * (1.0 - t))


var parcels: Dictionary[int, Parcel] = {}
var serial := 0


func launch(state: State, parcel: Parcel) -> bool:
	var held := state.held_item(parcel.owner)
	if held not in State.RAW and held not in State.CHOPPED:
		state._announce(parcel.owner, "Only throw raw or chopped ingredients")
		return false
	if parcels.size() >= LIMIT:
		state._announce(parcel.owner, "Pick up loose food first")
		return false
	serial += 1
	parcel.item = held
	state.hands[parcel.owner] = State.Item.EMPTY
	parcels[serial] = parcel
	return true


func collect(state: State, actor: int, id: int) -> bool:
	if not parcels.has(id) or state.held_item(actor) != State.Item.EMPTY:
		return false
	state.hands[actor] = parcels[id].item
	parcels.erase(id)
	return true


func place(state: State, id: int) -> bool:
	var parcel := parcels[id]
	if parcel.station == &"" or not state.accepts(parcel.station, parcel.item):
		return false
	var slot := state.slots[parcel.station]
	slot.item = state.loaded_pot() if slot.item == State.Item.POT else parcel.item
	slot.timer = 0.0
	parcels.erase(id)
	return true
