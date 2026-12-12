extends Control

## Untimed practice result. Short by design: it never scores, so it lists what
## the run covered and points at the real shift.

signal start_requested
signal home_requested

const WARM := Color("#f6f1e6")
const MUTED := Color("#8c9ab4")
const AMBER := Color("#ffc374")
const MINT := Color("#8ef1d8")


class View:
	var title := ""
	var note := ""
	var rows: Array[Dictionary] = []


@onready var heading: Label = %Heading
@onready var note_label: Label = %Note
@onready var stats: GridContainer = %Stats


func display(view: View) -> void:
	heading.text = view.title
	heading.modulate = MINT
	note_label.text = view.note
	_fill_rows(view.rows)


func _fill_rows(rows: Array[Dictionary]) -> void:
	for child in stats.get_children():
		stats.remove_child(child)
		child.queue_free()
	for row in rows:
		var label := Label.new()
		label.text = row.label
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", MUTED)
		var value := Label.new()
		value.text = row.value
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 17)
		value.add_theme_color_override("font_color", AMBER if row.accent else WARM)
		stats.add_child(label)
		stats.add_child(value)


func _start() -> void:
	start_requested.emit()


func _go_home() -> void:
	home_requested.emit()
