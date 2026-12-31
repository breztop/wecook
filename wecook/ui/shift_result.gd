extends Control

const Widgets := preload("res://ui/hud_widgets.gd")
signal restart_requested
signal home_requested

@onready var heading: Label = %Heading
@onready var details: Label = %Details


func display(title: String, summary: String) -> void:
	heading.text = title
	var lines := summary.split("\n")
	if lines.size() == 5:
		Widgets.fixed_label($Dialog,lines[0],Rect2(27,69,596,38),25,Color("#00797a"),&"",false,false)
		details.position.y = 111
		details.size.y = 154
		details.text = "\n".join([lines[1], lines[4], lines[2], lines[3]])
	else:
		details.text = summary


func _restart() -> void:
	restart_requested.emit()


func _go_home() -> void:
	home_requested.emit()
