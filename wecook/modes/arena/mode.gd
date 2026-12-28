extends "res://modes/room_mode.gd"


func _init() -> void:
	title = "Arena"
	directory = "wecook"
	room_controls = false


func host_enter() -> void:
	session.back_to_map()


func can_switch() -> bool:
	return session.on_map
