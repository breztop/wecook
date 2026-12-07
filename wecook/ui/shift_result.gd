extends Control

signal restart_requested
signal home_requested

@onready var heading: Label = %Heading
@onready var details: Label = %Details


func display(title: String, summary: String) -> void:
	heading.text = title
	details.text = summary


func _restart() -> void:
	restart_requested.emit()


func _go_home() -> void:
	home_requested.emit()
