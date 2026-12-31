extends "res://kitchen/world/food_flight.gd"

const SharedPass := preload("shared_pass.gd")


func reset() -> void:
	super.reset()
	food = SharedPass.new()


func _active(actor: int) -> bool:
	return super._active(actor) and not world.duel_state().carrying(actor)


func _clear(at: Vector3, ignore: Pass.Parcel = null) -> bool:
	return not world.obstacle_at(at) and super._clear(at,ignore)
