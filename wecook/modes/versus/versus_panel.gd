extends Control

const Match := preload("res://modes/versus/versus_match.gd")
const TEAL := Color("#00797a")
const CORAL := Color("#bc4136")
signal leave
signal back_to_room
var duel
var side: int
var dialog := Panel.new()
var ready_button: Button
var status: Label
var number: Label
var duration_picker: OptionButton


func _init() -> void:
	theme = preload("res://assets/ui/moon_dock_theme.tres")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.11, 0.52)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	dialog.theme_type_variation = &"DialogPanel"
	dialog.position = Vector2(310, 122)
	dialog.size = Vector2(660, 476)
	add_child(dialog)


func _label(text: String, x: int, y: int, width: int, font_size: int, color := Color("#392438")) -> Label:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.size = Vector2(width, font_size + 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.theme_type_variation = &"Display"
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.text = text
	dialog.add_child(label)
	return label


func _button(text: String, x: int, callback: Callable, paper := true) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(x, 392)
	button.size = Vector2(190, 56)
	button.add_theme_font_size_override("font_size", 20)
	if text == "Exit":
		button.theme_type_variation = &"Berry"
	elif paper:
		button.theme_type_variation = &"Paper"
	button.focus_mode = FOCUS_NONE
	dialog.add_child(button)
	button.pressed.connect(callback)
	return button


func _seat(text: String, x: int, y: int, tint: Color) -> Label:
	var panel := Panel.new()
	panel.theme_type_variation = &"MutedChip"
	panel.position = Vector2(x, y)
	panel.size = Vector2(238, 78)
	dialog.add_child(panel)
	var title := Label.new()
	title.text = text
	title.theme_type_variation = &"Display"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", tint)
	title.add_theme_font_size_override("font_size", 24)
	title.position = Vector2(0, 3)
	title.size = Vector2(238, 35)
	panel.add_child(title)
	var badge := Label.new()
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.position = Vector2(0, 38)
	badge.size = Vector2(238, 34)
	badge.add_theme_font_size_override("font_size", 21)
	panel.add_child(badge)
	return badge


var mine_badge: Label
var rival_badge: Label


func setup(session, results: bool) -> void:
	duel = session
	if duel.session.hosting:
		var world := _button("Map", 0, func(): duel.session.switch_mode(&"arena"))
		world.position = Vector2(700,-95)
	side = 1 if duel.session.hosting else 2
	if results:
		_scores(duel.round_data)
		_button("Back to room", 235, back_to_room.emit)
	else:
		_label("1v1 Duel", 0, 32, 660, 44)
		_label(tr(duel.arena_title), 0, 94, 660, 27, TEAL)
		_duration_selector()
		mine_badge = _seat("You", 42, 172, TEAL)
		rival_badge = _seat("Rival", 380, 172, CORAL)
		_label("VS", 282, 188, 96, 34, Color("#a65d2d"))
		_label(tr(duel.arena_help), 0, 270, 660, 24)
		_label("Keep your streak going to earn extra points.", 0, 312, 660, 19)
	ready_button = _button("Play again" if results else "Ready", 30 if results else 127, _ready_up, false)
	_button("Exit", 440 if results else 343, leave.emit)
	status = _label("", 0, 334, 660, 19, TEAL)
	status.visible = results
	duel.seats_changed.connect(_update_seats)
	duel.duration_changed.connect(_update_duration)
	_update_seats()


func _duration_selector() -> void:
	duration_picker = OptionButton.new()
	duration_picker.position = Vector2(242, 136)
	duration_picker.size = Vector2(176, 34)
	duration_picker.add_theme_font_size_override("font_size", 20)
	duration_picker.focus_mode = FOCUS_NONE
	for seconds in Match.DURATIONS:
		duration_picker.add_item("%02d:00" % (seconds / 60), seconds)
	dialog.add_child(duration_picker)
	duration_picker.item_selected.connect(func(index):
		if not duel.set_duration(duration_picker.get_item_id(index)):
			_update_duration()
	)
	_update_duration()


func _update_duration(_seconds := 0) -> void:
	if not is_instance_valid(duration_picker):
		return
	duration_picker.select(Match.DURATIONS.find(duel.duration_seconds))
	duration_picker.disabled = not duel.session.hosting or bool(duel.seats)


func _ready_up() -> void:
	if duel.session.switch_pending():
		return
	ready_button.disabled = true
	duel.ready_up()


func _update_seats() -> void:
	ready_button.disabled = bool(duel.seats & side)
	_update_duration()
	var mine := tr("Ready") if ready_button.disabled else tr("Waiting")
	var other := tr("Ready") if duel.seats & (3 - side) else tr("Waiting")
	status.text = "%s  ·  %s             %s  ·  %s" % [tr("You"), mine, tr("Rival"), other]
	if is_instance_valid(mine_badge):
		mine_badge.text = mine
		mine_badge.modulate = TEAL if ready_button.disabled else Color.WHITE
		rival_badge.text = other
		rival_badge.modulate = TEAL if duel.seats & (3 - side) else Color.WHITE


func _scores(result: Match) -> void:
	var win := result.winner()
	var title := "Draw" if not win else ("Victory" if win == side else "Defeat")
	if result.forfeited:
		title = "Rival forfeited" if win == side else "You forfeited"
	_label(title, 0, 15, 660, 38)
	_label("You", 22, 72, 196, 20, TEAL)
	_label("Rival", 442, 72, 196, 20, CORAL)
	var names := ["Points", "Orders served", "Orders expired", "Best streak", "Penalty"]
	for i in Match.Stat.COUNT:
		var y := 104 if not i else 133 + 37 * i
		var font_size := 39 if not i else 22
		_label(names[i], 220, y + (10 if not i else 0), 220, 20)
		_label(str(result.totals[(side - 1) * Match.Stat.COUNT + i]), 22, y, 196, font_size, TEAL)
		_label(str(result.totals[(2 - side) * Match.Stat.COUNT + i]), 442, y, 196, font_size, CORAL)


func show_countdown(seconds: int) -> void:
	if not number:
		dialog.size = Vector2(178, 148)
		dialog.position = Vector2(551, 286)
		number = _label("", 0, 16, 178, 94, TEAL)
		number.pivot_offset = number.size / 2
	number.text = str(seconds)
	number.scale = Vector2.ONE * 1.25
	number.create_tween().tween_property(number, "scale", Vector2.ONE, 0.35)
