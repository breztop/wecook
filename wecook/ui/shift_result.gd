extends Control

signal restart_requested
signal home_requested

@onready var heading: Label = %Heading
@onready var details: Label = %Details


func display(title: String, summary: String) -> void:
	heading.text = title
	var lines := summary.split("\n")
	if lines.size() == 5:
		var highlight := Label.new()
		highlight.text = lines[0]
		highlight.position = Vector2(27, 69)
		highlight.size = Vector2(596, 38)
		highlight.add_theme_font_size_override("font_size", 25)
		highlight.add_theme_color_override("font_color", Color("#00797a"))
		$Dialog.add_child(highlight)
		details.position.y = 111
		details.size.y = 154
		details.text = "\n".join([lines[1], lines[4], lines[2], lines[3]])
	else:
		details.text = summary


func _restart() -> void:
	restart_requested.emit()


func _go_home() -> void:
	home_requested.emit()
