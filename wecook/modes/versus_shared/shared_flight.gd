extends "res://kitchen/world/food_flight.gd"

const OwnPass := preload("shared_pass.gd")
const DuelState := preload("shared_state.gd")


func reset() -> void:
	super.reset()
	food = OwnPass.new()


func _owns_floor(actor: int, point: Vector3) -> bool:
	return point.x <= -1.8 if actor == 1 else point.x >= 1.8


func _path(actor: int, direction: Vector3, bias := 0.0, fine := false) -> Pass.Parcel:
	var parcel := super._path(actor,direction,bias,fine)
	if not _owns_floor(actor,parcel.throw_start) or not _owns_floor(actor,parcel.target):
		parcel.valid = false
	if parcel.station != &"" and DuelState.team_of(parcel.station) != actor:
		parcel.valid = false
	return parcel


func _clear(at: Vector3, ignore: Pass.Parcel = null) -> bool:
	if world.obstacle_at(at) or (ignore != null and not _owns_floor(ignore.owner,at)):
		return false
	return super._clear(at,ignore)


func nearby(actor: int) -> int:
	if not _active(actor) or world.duel_state().carrying(actor) or world.state.held_item(actor) != State.Item.EMPTY:
		return 0
	var best := PICKUP
	var choice := 0
	for id in food.parcels:
		var parcel := food.parcels[id]
		if parcel.owner != actor or parcel.age < Pass.TIME:
			continue
		var distance: float = world.cooks[actor].position.distance_to(parcel.target)
		if distance < best:
			best = distance
			choice = id
	return choice


func render() -> void:
	super.render()
	# Base co-op aim highlights a possible teammate interception in green.
	# In the rival arena only the original owner can collect.
	for root in dots.values():
		if root.visible:
			var ring: MeshInstance3D = root.get_child(9)
			ring.material_override.albedo_color = Color("#fff783")
			ring.scale = Vector3.ONE*.32
