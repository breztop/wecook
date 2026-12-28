extends Control

signal closed
var live: Label
var state_text: Label

func setup(level: String, records, stars: int, best: int) -> void:
	theme = preload("res://assets/ui/moon_dock_theme.tres")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.10, 0.16, 0.17, 0.42)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	var dialog := Panel.new()
	dialog.theme_type_variation = &"DialogPanel"
	dialog.position = Vector2(370, 134)
	dialog.size = Vector2(540, 452)
	add_child(dialog)
	var box := VBoxContainer.new()
	box.position = Vector2(32, 24)
	box.size = Vector2(476, 404)
	box.add_theme_constant_override("separation", 12)
	dialog.add_child(box)
	_label(box, tr("Scores") + " · " + tr(level), 28).theme_type_variation = &"Display"
	live = _label(box, "", 44)
	live.theme_type_variation = &"Display"
	live.add_theme_color_override("font_color", Color("#197b70"))
	state_text = _label(box, "", 21)
	for mode in [[tr("Solo"),false,false],[tr("Local"),true,false],[tr("Network duo"),true,true]]:
		var value: int = records.score(mode[1],mode[2]) if records else 0
		var count: int = records.stars(mode[1],mode[2]) if records else 0
		_label(box, "%s      %s" % [mode[0], "%d   %s" % [value,"★".repeat(count)] if value or count else tr("No record")], 21)
	_label(box, tr("Campaign best") + "     %s" % ("%d   %s" % [best,"★".repeat(stars)] if best or stars else tr("No record")), 21)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size.y = 52
	close.pressed.connect(closed.emit)
	box.add_child(close)

func _label(box: VBoxContainer, value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	box.add_child(label)
	return label

func refresh(state) -> void:
	live.text = tr("Current score") + "   %d" % state.score
	state_text.text = "%s   %d / %d / %d" % ["★".repeat(state.stars()) + "☆".repeat(3-state.stars()), state.rules.star_scores.x,state.rules.star_scores.y,state.rules.star_scores.z]
