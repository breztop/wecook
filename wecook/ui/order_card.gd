extends Panel

const PAPER := Color("#f1f3ff")
const MINT := Color("#8ef1d8")
const CORAL := Color("#ff9d91")

@onready var text: Label = %Text
@onready var track: ColorRect = %Track
@onready var bar: ColorRect = %Fill


func display(label: String, timed: bool, remaining: float, urgent: bool, can_serve: bool) -> void:
	text.text = label
	text.modulate = CORAL if urgent else (MINT if can_serve else PAPER)
	track.visible = timed
	bar.size.x = track.size.x * clampf(remaining, 0.0, 1.0)
	bar.color = CORAL if urgent else MINT
