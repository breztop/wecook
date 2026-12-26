extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const LIMIT := 16
# The two street pots can fall even when all throw slots are occupied.
const COOKWARE_LIMIT := 2
const RANGE := 4.5
const RELEASE_HEIGHT := 0.99
const TIME := 0.45


class Parcel:
	var item: int
	var owner: int
	var origin: Vector3
	var target: Vector3
	var station: StringName = &""
	var grounded := 0.0
	var heat := 0.0
	var age := 0.0
	var valid := true
	# Local authority only; already stored as actor and launch position on wire.
	var throw_start := Vector3.INF

	func cookware() -> bool:
		return item in State.POTS or item in State.SKILLETS

	func point(t: float) -> Vector3:
		var span := origin.slide(Vector3.UP).distance_to(target.slide(Vector3.UP))
		var arc := lerpf(0.28, 1.10, clampf(span / RANGE, 0.0, 1.0))
		return origin.lerp(target, t) + Vector3.UP * (4.0 * arc * t * (1.0 - t))


var parcels: Dictionary[int, Parcel] = {}
var serial := 0


func launch(state: State, parcel: Parcel) -> bool:
	if not parcel.valid:
		return false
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
	if parcels[id].cookware():
		state.pot_times[actor] = parcels[id].heat
	parcels.erase(id)
	return true


func place(state: State, id: int) -> bool:
	var parcel := parcels[id]
	if parcel.station == &"" or not state.accepts(parcel.station, parcel.item):
		return false
	var slot := state.slots[parcel.station]
	state.place_item(slot, parcel.item)
	parcels.erase(id)
	return true
