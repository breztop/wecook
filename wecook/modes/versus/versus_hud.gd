extends Panel

const HUD := preload("res://ui/kitchen_hud.gd")
const Match := preload("res://modes/versus/versus_match.gd")
const GOLD := Color("#ffc447")
const MINT := Color("#76e4dc")
var mine: Label
var theirs: Label
var timer: Label
var gap: Label
var mine_orders: Label
var rival_orders: Label
var pulses := {}
var _last := Vector2i.ZERO
var _leader := 0
var _highlight_until := 0.0
var _second := -1


func setup(hud: HUD, local_actor := 1) -> void:
	hud.top.get_node("LevelBadge").hide()
	hud.bottom.get_node("TimeBadge").hide()
	hud.players[clampi(local_actor - 1, 0, hud.players.size() - 1)].position.x = 447
	hud.top.position.x = 878
	hud.top.get_node("Pause").position.x = 306
	hud.top.get_node("Link").position.y = 85
	hud.top.get_node("Link").size.x = 297
	theme_type_variation = &"Chip"
	size = Vector2(297, 84)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.top.add_child(self)
	_label(5, 3, 83, 18, 15, GOLD).text = tr("You")
	_label(209, 3, 83, 18, 15, MINT).text = tr("Rival")
	mine = _label(5, 19, 83, 30, 27, GOLD)
	theirs = _label(209, 19, 83, 30, 27, MINT)
	timer = _label(88, 8, 121, 45, 31, Color.WHITE)
	# Show received order tallies and score lead at the same time. The
	# old tooltip-only lead change was invisible on mobile.
	mine_orders = _label(5, 49, 83, 15, 13, GOLD)
	rival_orders = _label(209, 49, 83, 15, 13, MINT)
	gap = _label(14, 64, 269, 18, 15, Color.WHITE)


func _label(x: int, y: int, w: int, h: int, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"Display"
	label.position = Vector2(x, y)
	label.size = Vector2(w, h)
	label.pivot_offset = label.size / 2
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _pulse(label: Label) -> void:
	var previous: Tween = pulses.get(label)
	if previous and previous.is_valid(): previous.kill()
	label.scale = Vector2.ONE * 1.10
	var tween := label.create_tween()
	pulses[label] = tween
	tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD)


func reset() -> void:
	for label in pulses:
		var tween: Tween = pulses[label]
		if tween and tween.is_valid(): tween.kill()
		if is_instance_valid(label): label.scale = Vector2.ONE
	pulses.clear()
	_last = Vector2i.ZERO
	_leader = 0
	_highlight_until = 0
	_second = -1


func display(view: HUD.View, rival: int, duration_seconds := Match.DURATION, rival_served := -1) -> void:
	var score := view.score.to_int()
	var seconds := ceili(duration_seconds - view.elapsed)
	mine.text = str(score)
	theirs.text = str(rival)
	mine_orders.text = tr("Served %d") % view.served
	rival_orders.text = tr("Served %d") % rival_served if rival_served >= 0 else tr("Served —")
	timer.text = view.clock
	timer.modulate = Color("#ff8777") if seconds <= 30 else Color.WHITE
	if seconds != _second and seconds <= 10:
		_pulse(timer)
	_second = seconds
	if score != _last.x:
		_pulse(mine)
	if rival != _last.y:
		_pulse(theirs)
	_last = Vector2i(score, rival)
	var lead := signi(score - rival)
	if lead and lead == -_leader:
		_highlight_until = view.elapsed + 1.4
		_pulse(gap)
	if lead:
		_leader = lead
	var text := tr("Tied")
	if lead:
		text = tr("Ahead by %d") % (score - rival) if lead > 0 else tr("Behind by %d") % (rival - score)
		if view.elapsed < _highlight_until:
			text = tr("Lead change!") + "  ·  " + text
	if seconds <= 30 and not lead and view.elapsed >= _highlight_until:
		text = tr("Final stretch") + "  ·  " + text
	gap.text = text
	gap.modulate = GOLD if lead > 0 else MINT if lead < 0 else Color.WHITE
	gap.tooltip_text = text
