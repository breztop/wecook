extends Control

signal play_requested
signal multiplayer_requested

@onready var title: Label = $Logo/Title


func _ready() -> void:
	$Briefing/Play.pressed.connect(play_requested.emit)
	$Briefing/Multiplayer.pressed.connect(multiplayer_requested.emit)
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property($Logo, "position:y", -10.0, 1.5).as_relative()
	bob.tween_property($Logo, "position:y", 10.0, 1.5).as_relative()
	for button in $Briefing.get_children():
		button.pivot_offset = button.size / 2
		button.mouse_entered.connect(_scale_button.bind(button, 1.055))
		button.mouse_exited.connect(_scale_button.bind(button, 1.0))


func _scale_button(button: Button, factor: float) -> void:
	button.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
			button, "scale", Vector2.ONE * factor, 0.18)


func show_configuration_error(message: String) -> void:
	$Error.show()
	$Error/Message.text = message
	$Briefing/Play.disabled = true
