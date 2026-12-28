extends Control

signal play_requested
signal multiplayer_requested
signal local_mode_requested(mode_id: StringName)

@onready var title: Label = $Logo/Title


func _ready() -> void:
	$Briefing/Play.pressed.connect(play_requested.emit)
	$Briefing/Multiplayer.pressed.connect(multiplayer_requested.emit)
	$Briefing/Challenge.pressed.connect(local_mode_requested.emit.bind(&"challenge"))
	$Briefing/FreeKitchen.pressed.connect(local_mode_requested.emit.bind(&"free_kitchen"))
	var mode_font := FontVariation.new()
	mode_font.base_font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	mode_font.fallbacks = [preload("res://assets/ui/fonts/Chinese.otf"), preload("res://cookbook/cookbook_bookface.otf"), preload("res://modes/challenge/challenge_cjk_supplement.otf"), preload("res://modes/free_kitchen/sandbox_glyphs.otf")]
	for button in [$Briefing/Challenge, $Briefing/FreeKitchen, $Briefing/Cookbook]:
		button.add_theme_font_override("font", mode_font)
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
