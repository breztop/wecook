extends Control

## Scored shift result. Score and stars come first, then the bookkeeping rows,
## and a short verdict line says what was missing when the shift failed.

signal restart_requested
signal home_requested

const WARM := Color("#f6f1e6")
const MUTED := Color("#8c9ab4")
const AMBER := Color("#ffc374")
const CORAL := Color("#ff9d91")
const MINT := Color("#8ef1d8")


class View:
	var title := ""
	var score := ""
	var stars := ""
	var verdict := ""
	var best := ""
	var cleared := false
	var rows: Array[Dictionary] = []


@onready var heading: Label = %Heading
@onready var score_label: Label = %Score
@onready var stars_label: Label = %Stars
@onready var verdict_label: Label = %Verdict
@onready var best_label: Label = %Best
@onready var stats: GridContainer = %Stats


func display(view: View) -> void:
	heading.text = view.title
	heading.modulate = MINT if view.cleared else CORAL
	score_label.text = view.score
	stars_label.text = view.stars
	stars_label.modulate = AMBER if view.cleared else MUTED
	verdict_label.text = view.verdict
	verdict_label.modulate = WARM if view.cleared else CORAL
	best_label.text = view.best
	_fill_rows(view.rows)


func display_online(hosting: bool) -> void:
	%Primary.visible = hosting
	%Secondary.text = "Back to room" if hosting else "Leave room"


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


func _restart() -> void:
	restart_requested.emit()


func _go_home() -> void:
	home_requested.emit()
