extends RefCounted

const STYLE := preload("res://assets/ui/moon_dock_theme.tres")


# Keep the established Chip palette, corner radius and shadow. PanelContainer
# only needs padding because its child widgets use automatic layout.
static func dark_panel(horizontal_padding: float) -> StyleBoxFlat:
	var box := STYLE.get_stylebox(&"panel", &"Chip").duplicate() as StyleBoxFlat
	box.content_margin_left = horizontal_padding
	box.content_margin_right = horizontal_padding
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	return box
