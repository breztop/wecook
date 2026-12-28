extends RefCounted

const BASE := Vector2(1280, 720)
const DEFAULT_MARGIN := 20
const MAX_MARGIN := 48
static var user_margin := DEFAULT_MARGIN


static func safe_rect(node: Control, include_user_margin := true) -> Rect2:
	var rect := node.get_viewport_rect()
	if OS.has_feature("android"):
		var safe := node.get_screen_transform().affine_inverse() * Rect2(DisplayServer.get_display_safe_area())
		safe = safe.intersection(rect)
		if safe.has_area():
			rect = safe
	if include_user_margin:
		# Authored logical units; never trim display-safe-area vertically.
		var margin := minf(clampi(user_margin, 0, MAX_MARGIN), rect.size.x * .08)
		rect.position.x += margin
		rect.size.x -= margin * 2
	return rect


# Offset authored 1280x720 controls as a group. Stage, overlays and the
# joystick retain their full viewport, including on a live resize.
static func fit_page(page: Control) -> void:
	var nodes: Array[Control] = []
	for child in page.get_children():
		if child is Control and child.anchor_right == 0 and child.anchor_bottom == 0:
			nodes.append(child)
	var layout := func():
		var safe := safe_rect(page, false)
		var scale := minf(1, minf(safe.size.x / BASE.x, safe.size.y / BASE.y))
		var origin := safe.get_center() - BASE * scale * 0.5
		var previous: Vector2 = page.get_meta("layout_origin", Vector2.ZERO)
		var old_scale: float = page.get_meta("layout_scale", 1.0)
		for child in nodes:
			if is_instance_valid(child):
				child.position = origin + (child.position - previous) * scale / old_scale
				child.scale *= scale / old_scale
		page.set_meta("layout_origin", origin)
		page.set_meta("layout_scale", scale)
	page.resized.connect(layout)
	layout.call()
