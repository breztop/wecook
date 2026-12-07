extends Control

signal start_requested(local_co_op: bool)
signal practice_requested

@onready var details: Label = %Details
@onready var record: Label = %Record


func display(description: String, best_scores: String) -> void:
	details.text = description
	record.text = best_scores


func show_configuration_error(message: String) -> void:
	%Title.text = "Level configuration error"
	display(message, "")
	for button: Button in [%Solo, %CoOp, %Practice]:
		button.disabled = true


func _start_solo() -> void:
	start_requested.emit(false)


func _start_co_op() -> void:
	start_requested.emit(true)


func _start_practice() -> void:
	practice_requested.emit()
