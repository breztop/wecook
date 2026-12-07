extends Control

signal start_requested
signal home_requested


func _start() -> void:
	start_requested.emit()


func _go_home() -> void:
	home_requested.emit()
