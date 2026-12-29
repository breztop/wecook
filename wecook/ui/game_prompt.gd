extends Control
## A shared game dialog in the existing game viewport. The fullscreen
## shade blocks pointer input to the page; callers own their actions.

signal confirmed
signal canceled

const CARD := preload("res://assets/ui/moon_dock_theme.tres")
var _heading := ""
var _message := ""
var _ok := ""
var _back := ""
var _danger := false
var dismiss_on_outside := false
var _body := Label.new()
var _title := Label.new()
var _accept := Button.new()
var _cancel := Button.new()
var _plate := Panel.new()
var _veil: CanvasLayer
var _shade: ColorRect
var _prior_focus: Control
var _margin: MarginContainer


func _init() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = CARD
	process_mode = Node.PROCESS_MODE_ALWAYS


func configure(heading: String, message: String, ok: String, back := "", danger := false) -> void:
	_heading = heading
	_message = message
	_ok = ok
	_back = back
	_danger = danger


func _ready() -> void:
	add_to_group(&"game_modal_prompt")
	_veil = CanvasLayer.new()
	_veil.layer = 90
	_veil.visible = false
	add_child(_veil)
	_shade = ColorRect.new()
	_shade.theme = CARD
	_shade.color = Color(0.10, 0.16, 0.17, 0.38)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.gui_input.connect(_shade_input)
	visibility_changed.connect(func(): _veil.visible = visible)
	_plate.theme_type_variation = &"DialogPanel"
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.add_child(_plate)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	resized.connect(_fit_card)
	get_viewport().size_changed.connect(_fit_card)
	var margin := MarginContainer.new()
	_margin = margin
	margin.minimum_size_changed.connect(_fit_card.call_deferred)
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
	_prior_focus = get_viewport().gui_get_focus_owner()
	show()
	_fit_card()
	_fit_card.call_deferred()
	for button in [_cancel, _accept]:
		var other := _accept if button == _cancel or not _cancel.visible else _cancel
		for property in ["focus_next", "focus_previous", "focus_neighbor_left", "focus_neighbor_right", "focus_neighbor_top", "focus_neighbor_bottom"]:
			button.set(property, button.get_path_to(other))
	if _cancel.visible:
		_cancel.grab_focus()
	else:
		_accept.grab_focus()


func _fit_card() -> void:
	if not is_inside_tree() or not is_instance_valid(_margin):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var width := minf(640, maxf(300, viewport_size.x - 64))
	var height := minf(maxf(330, _margin.get_combined_minimum_size().y + 12), maxf(220, viewport_size.y - 48))
	_plate.offset_left = -width / 2.0
	_plate.offset_right = width / 2.0
	_plate.offset_top = -height / 2.0
	_plate.offset_bottom = height / 2.0


func _shade_input(event: InputEvent) -> void:
	if not visible:
		return
	_shade.accept_event()
	if not dismiss_on_outside:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_cancel_prompt()
	elif event is InputEventScreenTouch and not event.pressed:
		_cancel_prompt()


func _restore_focus() -> void:
	if is_instance_valid(_prior_focus) and _prior_focus.is_visible_in_tree():
		_prior_focus.grab_focus()
	_prior_focus = null


func _confirm_prompt() -> void:
	if not visible:
		return
	hide()
	_restore_focus()
	confirmed.emit()


func _cancel_prompt() -> void:
	if not visible:
		return
	hide()
	_restore_focus()
	canceled.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		# Escape is also bound to the gameplay pause action. Consume it for
		# the modal before the game's next physics tick.
		get_tree().root.set_meta(&"modal_cancel_frame", Engine.get_process_frames())
		_cancel_prompt()
