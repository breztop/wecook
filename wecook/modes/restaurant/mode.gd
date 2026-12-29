extends "res://modes/arena/mode.gd"


func _init() -> void:
	super()
	title = "Corner Grill"
	max_players = 4
	version = 2 # shared kitchen item/recipe state, no old restaurant schema compatibility


func visit(stop: int) -> void:
	if not session.hosting or not session.on_map or session.switch_pending():
		return
	send(PackedByteArray([stop]))
	_open(stop)


func _open(stop: int) -> void:
	session.on_map = false
	game._open_restaurant(stop)


func receive(sender: int, data: PackedByteArray) -> void:
	if sender != 1 or session.hosting or not session.on_map or data.size() != 1 or data[0] >= 9:
		return
	_open(data[0])
