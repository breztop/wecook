extends "res://modes/arena/mode.gd"

const District := preload("res://ui/district.gd")


func _init() -> void:
	super()
	title = "Corner Grill"
	max_players = 4
	version = 7 # Host-authoritative loose food and throw action require a compatible peer


func visit(stop: int) -> void:
	if not session.hosting or not session.on_map or session.switch_pending() or stop not in range(District.SHOPS.size()):
		return
	send(PackedByteArray([stop]))
	_open(stop)


func _open(stop: int) -> void:
	session.on_map = false
	game._open_restaurant(stop)


func receive(sender: int, data: PackedByteArray) -> void:
	if sender != 1 or session.hosting or not session.on_map or data.size() != 1 or data[0] >= District.SHOPS.size():
		return
	_open(data[0])
