extends Control

signal resume_requested
signal restart_requested


func _resume() -> void:
	resume_requested.emit()


func _restart() -> void:
	restart_requested.emit()
