extends "res://game/local_input.gd"

const Seat := preload("res://modes/local_duel/local_duel_input.gd")
var seats: Array[Seat] = []


func _init() -> void:
	for i in [1,2]:
		var source:=Seat.new()
		source.side=i
		seats.append(source)


func sample() -> void:
	for source in seats:
		source.blocked=blocked
		source.sample()


func flush() -> void:
	buffer.clear()
	for source in seats:
		source.blocked=blocked
		source.flush()


func movement(actor_id: int, _co_op: bool) -> Vector2:
	return seats[actor_id-1].movement(1,false)


func use_pressed(actor_id: int) -> bool:
	return seats[actor_id-1].use_pressed(1)


func use_held(actor_id: int) -> bool:
	return seats[actor_id-1].use_held(1)


func dash_pressed(actor: int) -> bool:
	return seats[actor-1].dash_pressed(1)


func throwing(actor: int) -> bool:
	return seats[actor-1].throwing(1)


func released_throw(actor: int) -> bool:
	return seats[actor-1].released_throw(1)
