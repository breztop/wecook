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
	state.flight_set_hand(parcel.owner, State.Item.EMPTY, 0.0)
	parcels[serial] = parcel
	return true


func collect(state: State, actor: int, id: int) -> bool:
	if not parcels.has(id) or state.held_item(actor) != State.Item.EMPTY:
		return false
	state.flight_set_hand(actor, parcels[id].item, parcels[id].heat)
	parcels.erase(id)
	return true


func place(state: State, id: int) -> bool:
	var parcel := parcels[id]
	if parcel.station == &"" or not state.accepts(parcel.station, parcel.item):
		return false
	state.flight_place(parcel.station, parcel.item)
	parcels.erase(id)
	return true


const PARCEL_FIELDS := 9

func encode_loose(stations: Array) -> PackedInt32Array:
	var loose := PackedInt32Array()
	for id in parcels:
		var p := parcels[id]
		loose.append_array(PackedInt32Array([id, p.item, p.owner, roundi(p.age * 1000),
				roundi(p.origin.x * 1000), roundi(p.origin.z * 1000), roundi(p.target.x * 1000),
				roundi(p.target.z * 1000), stations.find(p.station)]))
	return loose


static func decode_loose(data: PackedInt32Array, stations: Array, actors: Array, bounds: Vector2, anchor_y: Callable, height := Callable()):
	if data.size() % PARCEL_FIELDS or data.size() > PARCEL_FIELDS * (LIMIT + COOKWARE_LIMIT):
		return null
	var food := new()
	var cookware := 0
	for i in range(0, data.size(), PARCEL_FIELDS):
		var id := data[i]
		var p := Parcel.new()
		p.item = data[i + 1]
		p.owner = data[i + 2]
		p.age = data[i + 3] / 1000.0
		p.origin = Vector3(data[i + 4], RELEASE_HEIGHT * 1000, data[i + 5]) / 1000.0
		if height.is_valid():
			p.origin.y += float(height.call(p.origin))
		p.target = Vector3(data[i + 6], 0, data[i + 7]) / 1000.0
		var index := data[i + 8]
		if id <= 0 or food.parcels.has(id) or p.owner not in actors or p.age < 0 or p.age > TIME:
			return null
		if p.cookware():
			cookware += 1
			if cookware > COOKWARE_LIMIT or p.age != TIME or index != -1:
				return null
		elif p.item not in State.RAW and p.item not in State.CHOPPED:
			return null
		if index < -1 or index >= stations.size():
			return null
		for point in [p.origin, p.target]:
			if absf(point.x) > bounds.x+0.32 or absf(point.z) > bounds.y+0.32:
				return null
		if index >= 0:
			p.station = stations[index]
			p.target.y = float(anchor_y.call(p.station))
		food.parcels[id] = p
		food.serial = maxi(food.serial, id)
	return food if food.parcels.size() - cookware <= LIMIT else null
