extends Control

signal start_requested(local_co_op: bool)
signal practice_requested
signal level_requested(index: int)
signal cancelled

@onready var details: Label = $Briefing/Details
@onready var record: Label = $Briefing/Record
@onready var pins: Array[Button] = [$Level01, $Level02]


func _ready() -> void:
	$Back.pressed.connect(cancelled.emit)
	$Briefing/Solo.pressed.connect(start_requested.emit.bind(false))
	$Briefing/CoOp.pressed.connect(start_requested.emit.bind(true))
	$Briefing/Practice.pressed.connect(practice_requested.emit)
	for i in pins.size():
		pins[i].pressed.connect(level_requested.emit.bind(i))
		pins[i].pivot_offset = pins[i].size / 2
	select_level(0)
	var bounce := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bounce.tween_property($Pointer, "position:y", 173.0, 0.52)
	bounce.tween_property($Pointer, "position:y", 164.0, 0.52)


func select_level(index: int) -> void:
	$Route.select(index)
	$Pointer.position.x = pins[index].get_rect().get_center().x - $Pointer.size.x * 0.5
	$Briefing/Name.text = ["Orbital Pier", "Blossom Market"][index]
	for i in pins.size():
		pins[i].theme_type_variation = &"" if index == i else &"Paper"
		pins[i].scale = Vector2.ONE * (1.12 if index == i else 0.86)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		level_requested.emit(0)
	elif event.is_action_pressed("ui_right"):
		level_requested.emit(1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(50, 94, 1180, 446).has_point(event.position):
			level_requested.emit(0 if event.position.x < 640 else 1)


func display(description: String, best_scores: String) -> void:
	details.text = description
	record.text = best_scores
	_set_enabled(true)


func show_configuration_error(message: String) -> void:
	details.text = message
	record.text = ""
	_set_enabled(false)


func _set_enabled(enabled: bool) -> void:
	for button in [$Briefing/Solo, $Briefing/CoOp, $Briefing/Practice]:
		button.disabled = not enabled
