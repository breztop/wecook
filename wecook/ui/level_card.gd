extends Panel

signal start_requested(level_id: StringName, co_op: bool, practice: bool)
signal selected(level_id: StringName)

var level_id: StringName
var available := false

@onready var accent: ColorRect = %Accent
@onready var header: Button = %Header
@onready var goal: Label = %Goal
@onready var record: Label = %Record
@onready var solo: Button = %Solo
@onready var co_op_button: Button = %CoOp
@onready var practice: Button = %Practice


func display(entry: Dictionary) -> void:
	level_id = entry.id
	available = entry.available
	header.text = entry.title
	goal.text = entry.goal_text
	record.text = entry.record_text
	solo.disabled = not available
	co_op_button.disabled = not available
	practice.disabled = not available
	modulate = Color.WHITE if available else Color(0.72, 0.76, 0.84, 0.7)


func set_selected(on: bool) -> void:
	header.set_pressed_no_signal(on)
	accent.visible = on


func _pick() -> void:
	selected.emit(level_id)


func _start(co_op: bool) -> void:
	start_requested.emit(level_id, co_op, false)


func _start_practice() -> void:
	start_requested.emit(level_id, false, true)
