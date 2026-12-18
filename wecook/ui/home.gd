extends Control

signal start_requested(local_co_op: bool)
signal practice_requested
signal level_requested(index: int)

@onready var title: Label = %Title
@onready var details: Label = %Details
@onready var record: Label = %Record
@onready var start_buttons: Array[Button] = [%Solo, %CoOp, %Practice]


func select_level(index: int) -> void:
	var button: Button = %Level01 if index == 0 else %Level02
	button.set_pressed_no_signal(true)
	$Route.select(index)
	$Briefing/District.text = ["01    /    ORBITAL PIER", "02    /    BLOSSOM MARKET"][index]
	$Briefing/Heading.text = ["First Shift", "Relay Shift"][index]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_request_level(0)
	elif event.is_action_pressed("ui_right"):
		_request_level(1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(445, 115, 790, 440).has_point(event.position):
			_request_level(0 if event.position.x < 840 else 1)


func display(description: String, best_scores: String) -> void:
	title.text = "wecook"
	details.text = description
	record.text = best_scores
	for button in start_buttons:
		button.disabled = false


func show_configuration_error(message: String) -> void:
	title.text = "Level configuration error"
	details.text = message
	record.text = ""
	for button in start_buttons:
		button.disabled = true


func _request_level(index: int) -> void:
	level_requested.emit(index)


func _start_solo() -> void:
	start_requested.emit(false)


func _start_co_op() -> void:
	start_requested.emit(true)


func _start_practice() -> void:
	practice_requested.emit()
