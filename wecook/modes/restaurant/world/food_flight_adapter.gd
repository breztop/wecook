extends Node3D
## Restaurant uses campaign's flight simulation and arc/view, adapting its
## existing one-based flight IDs to the restaurant's zero-based seat IDs.
const Flight := preload("res://kitchen/world/food_flight.gd")
const Map := preload("res://modes/restaurant/levels/corner.gd")
const Kitchen := preload("res://kitchen/rules/kitchen_state.gd")
const Menu := preload("res://modes/restaurant/data/menu.gd")
const Cooking := preload("res://modes/restaurant/rules/cooking.gd")

class Inventory extends Kitchen:
	var service: Dictionary
	var runtime: Cooking
	func _init():
		super(Kitchen.Rules.new())
	func held_item(actor: int) -> Item:
		return Item.PLATE if actor-1 in service.offline else runtime.ensure(service).held_item(actor)
	func flight_set_hand(actor: int, item: Item, heat: float) -> void:
		runtime.set_hand(service,actor-1,item,heat)
	func accepts(id: StringName, item: Item) -> bool:
		var m: Dictionary = service.stations[String(id).to_int()]
		if m.kind in ["table","trash","rack","washer"] or m.get("fire",false) or m.get("pickup",false):
			return false
		var core := runtime.ensure(service)
		return runtime.bind(service,String(id).to_int()) != null and core.accepts(id,item)
	func flight_place(id: StringName, item: Item) -> void:
		var m: Dictionary = service.stations[String(id).to_int()]
		var core := runtime.ensure(service)
		var slot := runtime.bind(service,String(id).to_int())
		if slot == null: return
		core.place_item(slot,item)
		Cooking.publish_station(m,slot)

class Tabletop extends RefCounted:
	var root: Node3D
	var item_view: Node3D
	var reach_size := Vector2(1.09,1.09)
	var global_basis: Basis:
		get: return root.global_basis
	func to_local(point: Vector3) -> Vector3:
		return root.to_local(point)

class ServiceFlight extends Flight:
	func _clear(at: Vector3, ignore: Pass.Parcel = null) -> bool:
		for cell: Vector2i in Map.occupied(world.state.service.stations):
			var offset: Vector3 = at - Map.world(cell)
			if absf(offset.x) < .86 and absf(offset.z) < .86:
				return false
		return _parcel_clear(at,ignore)
	func _working(actor: int) -> bool:
		return world.service_workers[actor-1] >= 0

var bounds := Vector2(7.8,5.4)
var motion = null
var shift_paused := true
var actor_ids: Array[int] = []
var cooks := {}
var stations := {}
var portion_scenes: Dictionary[int,PackedScene] = {}
var service_workers: Array = []
var state := Inventory.new()
var flight := ServiceFlight.new()
var room
var epoch := -1
var phase := ""
var station_views: Array = []

func _ready():
	add_child(flight)

func fallen(actor: int) -> bool:
	return actor-1 in state.service.offline

func refresh(s: Dictionary, workers: Array,runtime: Cooking) -> void:
	state.service = s
	state.runtime = runtime
	state.phase = Kitchen.Phase.RUNNING if s.phase == "open" else Kitchen.Phase.FINISHED
	shift_paused = s.paused or s.phase != "open"
	service_workers = workers
	if epoch != s.round or phase != s.phase:
		flight.reset()
		epoch = s.round
		phase = s.phase
	actor_ids.clear()
	for p in s.players:
		actor_ids.append(p+1)
		cooks[p+1]=room.chefs[p]
	if is_same(station_views,room.stations):
		return
	station_views=room.stations
	stations.clear()
	for i in room.stations.size():
		var table := Tabletop.new()
		table.root=room.stations[i].root
		table.item_view=room.stations[i].item
		stations[StringName(str(i))]=table

func can_throw(p: int) -> bool:
	return not shift_paused and p+1 in actor_ids and not fallen(p+1) and (state.held_item(p+1) in Kitchen.RAW or state.held_item(p+1) in Kitchen.CHOPPED) and cooks[p+1].dash_left<=0

func launch(p: int, axis: Vector2) -> bool:
	return can_throw(p) and flight.launch(p+1,axis)

func nearby(p: int) -> int:
	return flight.nearby(p+1)

func pick(p: int, id: int) -> bool:
	return flight.pick(p+1,id)

func step(dt: float) -> void:
	var locks := {}
	for p in service_workers.size():
		if service_workers[p]>=0: locks[p+1]=true
	flight.advance(dt,locks)

func aim(p: int, held: bool, axis: Vector2) -> void:
	flight.aiming[p+1] = held and can_throw(p)
	room.chefs[p].aiming = flight.aiming[p+1]
	flight.aim_axes[p+1] = axis

func encode() -> PackedInt32Array:
	return flight.food.encode_loose(stations.keys())

func apply_packet(data: PackedInt32Array) -> bool:
	var food = Flight.Pass.decode_loose(data,stations.keys(),actor_ids,bounds,
		func(id): return stations[id].item_view.global_position.y)
	if food == null: return false
	flight.food=food
	return true
