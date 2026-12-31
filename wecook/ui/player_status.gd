extends Panel
## One presentation path for every mode: held item, focused target, and ingredient icons.
const FIRST := Color(0.0, 0.4745, 0.4784, 1.0)
const OTHER := Color("#d34d3a")
var _last_status: Array = []
var paint_revision := 0

func configure_actor(actor: int) -> void:
	$Player.text = "P%d" % actor
	$Player.add_theme_color_override("font_color", FIRST if actor == 1 else OTHER)
func display_status(held_text: String, hint_text: String, texture: Texture2D, preview: bool, parts: Array = []) -> void:
	var icon := $FoodIcon as TextureRect
	var held := $HeldItem as Label
	var hint := $InteractionHint as Label
	# Keep the cache with the actual widget, not with the caller's dictionary.
	# A visibility/position change (for instance a remote mobile card) also
	# invalidates the layout. Cache only the displayed state, not mode data.
	var status := [held_text, hint_text, texture, preview, parts, hint.visible, hint.position.y, held.position.y]
	if status == _last_status: return
	status[4] = parts.duplicate()
	_last_status = status
	paint_revision += 1
	icon.texture = texture
	icon.visible = texture != null and (not preview or hint.visible)
	held.offset_left = 94 if icon.visible and not preview else 65
	hint.offset_left = 94 if icon.visible and preview else 65
	icon.position.y = hint.position.y + 7 if preview else held.position.y
	for j in parts.size():
		if j == icon.get_child_count():
			var piece := TextureRect.new()
			piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			piece.size = Vector2(22, 22)
			piece.position = Vector2(j * 24, 1)
			piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.add_child(piece)
		icon.get_child(j).texture = parts[j]
	for j in icon.get_child_count():
		icon.get_child(j).visible = j < parts.size()
	if not parts.is_empty():
		icon.show()
		held.offset_left = 68 + 24 * parts.size()
	held.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	held.text = held_text
	hint.text = hint_text
