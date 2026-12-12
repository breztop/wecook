extends Control

signal play_requested
signal online_requested

@onready var title: Label = %Title
@onready var details: Label = %Details
@onready var record: Label = %Record


func display(description: String, best_scores: String) -> void:
	title.text = "Moon Dock Kitchen"
	details.text = description
	record.text = best_scores


func show_configuration_error(message: String) -> void:
	title.text = "Level configuration error"
	details.text = message
	record.text = ""


func _play() -> void:
	play_requested.emit()


func _online() -> void:
	online_requested.emit()
