extends Window
## A shared, borderless game dialog. Window exclusivity provides modal
## input isolation; callers retain ownership of their actions and cancellation.

signal confirmed
signal canceled

const CARD := preload("res://assets/ui/moon_dock_theme.tres")
var _heading := ""
var _message := ""
var _ok := ""
var _back := ""
var _danger := false
var _body := Label.new()
var _title := Label.new()
var _accept := Button.new()
var _cancel := Button.new()
var _plate := Panel.new()
var _veil: CanvasLayer


func _init() -> void:
	visible = false
	transient = true
	exclusive = true
	borderless = true
	unresizable = true
	theme = CARD
	transparent_bg = true
	close_requested.connect(_cancel_prompt)


func configure(heading: String, message: String, ok: String, back := "", danger := false) -> void:
	_heading = heading
	_message = message
	_ok = ok
	_back = back
	_danger = danger


func _ready() -> void:
	_veil = CanvasLayer.new()
	_veil.layer = 90
	_veil.visible = false
	get_tree().root.add_child(_veil)
	var shade := ColorRect.new()
	shade.color = Color(0.10, 0.16, 0.17, 0.38)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.add_child(shade)
	visibility_changed.connect(func(): _veil.visible = visible)
	_plate.theme_type_variation = &"DialogPanel"
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_plate)
	var margin := MarginContainer.new()
	_plate.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(key, 26)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	_title.theme_type_variation = &"Display"
	_title.add_theme_font_size_override("font_size", 38)
	_title.add_theme_color_override("font_color", Color("#00797a"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	var line := ColorRect.new()
	line.color = Color("#dec7a3")
	line.custom_minimum_size.y = 2
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	_body.add_theme_font_size_override("font_size", 26)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	for button in [_cancel, _accept]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 70
		button.add_theme_font_size_override("font_size", 24)
		buttons.add_child(button)
	_cancel.theme_type_variation = &"Paper"
	_accept.pressed.connect(_confirm_prompt)
	_cancel.pressed.connect(_cancel_prompt)


func open() -> void:
	_title.text = _heading
	_body.text = _message
	_accept.text = _ok
	_cancel.text = _back
	_cancel.visible = not _back.is_empty()
	_accept.theme_type_variation = &"Berry" if _danger else &""
	# Embedded window coordinates follow the game's viewport, not the
	# physical Android display. Fit longer help copy without small text.
	var viewport_size := get_tree().root.get_visible_rect().size
	var width := mini(640, maxi(300, int(viewport_size.x) - 64))
	var height := mini(370 if _message.length() > 85 else 294, maxi(220, int(viewport_size.y) - 48))
	popup_centered(Vector2i(width, height))
	if _cancel.visible:
		_cancel.grab_focus()
	else:
		_accept.grab_focus()


func _confirm_prompt() -> void:
	if not visible:
		return
	hide()
	confirmed.emit()


func _cancel_prompt() -> void:
	if not visible:
		return
	hide()
	canceled.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		set_input_as_handled()
		_cancel_prompt()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		_cancel_prompt()


func _exit_tree() -> void:
	if is_instance_valid(_veil):
		_veil.hide()
		_veil.queue_free()
