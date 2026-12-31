extends RefCounted
## Runtime builders use the same themed widgets as authored HUD scenes.
## Geometry, translations and business content stay with the mode adapter.
const PLAYER_STATUS := preload("res://ui/player_status.tscn")
const BACKDROP := preload("res://ui/modal_backdrop.tscn")

static func player_card(parent: Node, actor: int) -> Panel:
	var card := PLAYER_STATUS.instantiate() as Panel
	parent.add_child(card)
	card.configure_actor(actor)
	return card

static func label(parent: Node, value: String, font_size := -1, tint: Variant = null, center := true, font: Font = null) -> Label:
	var result := Label.new()
	result.text = value
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if font_size >= 0: result.add_theme_font_size_override("font_size",font_size)
	if tint != null: result.add_theme_color_override("font_color",tint)
	if font != null: result.add_theme_font_override("font",font)
	parent.add_child(result)
	return result

static func fixed_label(parent: Node, value: String, rect: Rect2, font_size: int, tint: Color, variation := &"Display", center := true, vertical := true) -> Label:
	var result := label(parent,value,font_size,tint,center)
	result.theme_type_variation = variation
	result.position = rect.position
	result.size = rect.size
	if vertical: result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return result

static func button(parent: Node, value: String, callback: Callable, minimum := Vector2.ZERO, variant := &"", font_size := -1, font: Font = null, focus := Control.FOCUS_NONE) -> Button:
	var result := Button.new()
	result.text = value
	result.custom_minimum_size = minimum
	result.focus_mode = focus
	result.theme_type_variation = variant
	if font_size >= 0: result.add_theme_font_size_override("font_size",font_size)
	if font != null: result.add_theme_font_override("font",font)
	result.pressed.connect(callback)
	parent.add_child(result)
	return result

static func row(parent: Node, separation := 8) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation",separation)
	parent.add_child(result)
	return result

static func column(parent: Node, separation := 9) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation",separation)
	parent.add_child(result)
	return result

static func fixed_panel(parent: Node, rect: Rect2, variant := &"DialogPanel") -> Panel:
	var result := Panel.new()
	result.theme_type_variation = variant
	result.position = rect.position
	result.size = rect.size
	parent.add_child(result)
	return result

static func dialog_column(parent: Control, offset: Vector2, width: float, style: StyleBox, align: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel",style)
	panel.set_anchors_and_offsets_preset(align)
	panel.grow_horizontal = _growth(panel.anchor_left)
	panel.grow_vertical = _growth(panel.anchor_top)
	panel.position += offset
	return column(panel)

static func _growth(anchor: float) -> int:
	return Control.GROW_DIRECTION_BOTH if anchor == .5 else (Control.GROW_DIRECTION_BEGIN if anchor == 1 else Control.GROW_DIRECTION_END)

static func shade(parent: Node, tint := Color(.10,.16,.17,.42)) -> ColorRect:
	var result := BACKDROP.instantiate() as ColorRect
	parent.add_child(result)
	result.color = tint
	result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return result

static func pulse(control: Control, factor: float, seconds: float, transition := Tween.TRANS_LINEAR) -> Tween:
	control.scale = Vector2.ONE * factor
	var animation := control.create_tween()
	animation.tween_property(control,"scale",Vector2.ONE,seconds).set_trans(transition)
	return animation
