extends Control

signal open_requested(create: bool, public_room: bool, players: int, address: String, port: int)
signal level_requested(id: StringName)
signal start_requested
signal leave_requested

const Session := preload("res://game/online_session.gd")
const LOBBY_THEME := preload("res://ui/moon_dock_theme.tres")

var _connection := VBoxContainer.new()
var _room := VBoxContainer.new()
var _transport := OptionButton.new()
var _size := OptionButton.new()
var _address := LineEdit.new()
var _port := SpinBox.new()
var _status := Label.new()
var _code := Button.new()
var _levels := OptionButton.new()
var _start := Button.new()
var _leave := Button.new()
var _public_available := false


func _ready() -> void:
	theme = LOBBY_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#0b1222")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.custom_minimum_size.x = 620
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "Online kitchen"
	heading.add_theme_font_size_override("font_size", 31)
	column.add_child(heading)
	column.add_child(_connection)
	_connection.add_theme_constant_override("separation", 8)
	_transport.add_item("Local network")
	_transport.add_item("Public invite")
	_transport.item_selected.connect(_show_transport.unbind(1))
	_add_field(_connection, "Connection", _transport)
	for players in range(2, 5):
		_size.add_item("%d players" % players, players)
	_add_field(_connection, "Room size", _size)
	_address.placeholder_text = "Host address"
	_add_field(_connection, "Join with", _address)
	_port.min_value = 1
	_port.max_value = 65535
	_port.value = Session.PORT
	_add_field(_connection, "Port", _port)
	var buttons := HBoxContainer.new()
	_connection.add_child(buttons)
	_button(buttons, "Create room", _open.bind(true))
	_button(buttons, "Join room", _open.bind(false))
	column.add_child(_room)
	_room.add_theme_constant_override("separation", 8)
	_room.add_child(_code)
	_code.pressed.connect(func() -> void: DisplayServer.clipboard_set(_code.get_meta("invite", "")))
	_add_field(_room, "Shift", _levels)
	_levels.item_selected.connect(func(index: int) -> void: level_requested.emit(_levels.get_item_metadata(index)))
	_room.add_child(_start)
	_start.text = "Start shift"
	_start.pressed.connect(func() -> void: start_requested.emit())
	column.add_child(_status)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_leave)
	_leave.pressed.connect(func() -> void: leave_requested.emit())
	_show_transport()


func display(session: Session, entries: Array, reason := "") -> void:
	var offline := session.phase == Session.Phase.CLOSED
	_connection.visible = offline
	_room.visible = not offline
	_leave.text = "Back" if offline else "Leave room"
	_public_available = not session.signal_url().is_empty()
	_transport.set_item_disabled(1, not _public_available)
	_code.visible = not session.invite.is_empty()
	_code.text = "Invite %s  ·  Copy" % session.invite
	_code.set_meta("invite", session.invite)
	_levels.get_parent().visible = not offline and session.phase != Session.Phase.CONNECTING
	_levels.disabled = not session.hosting
	_levels.clear()
	for entry in entries:
		if not entry.available:
			continue
		var index := _levels.item_count
		_levels.add_item(entry.title)
		_levels.set_item_metadata(index, entry.id)
		if entry.id == session.level_id:
			_levels.select(index)
	_start.visible = session.hosting and not offline and session.phase != Session.Phase.CONNECTING
	_start.disabled = not session.can_start()
	if not reason.is_empty():
		_status.text = reason
	elif offline:
		if not session.available():
			_status.text = "Install NetLink to play online."
		else:
			_status.text = "" if _public_available else "Public rooms are unavailable until a signaling address is configured."
	elif session.phase == Session.Phase.CONNECTING:
		_status.text = "Connecting…" if session.invite.is_empty() else "Waiting for players to join."
	elif session.phase == Session.Phase.LOADING:
		_status.text = "%d/%d players loaded" % [session.ready_count(), session.seats.size()] if session.hosting else "Level loaded. Waiting for the host."
	else:
		_status.text = "%d/%d players in the room" % [session.seats.size(), session.capacity]


func _show_transport() -> void:
	var public_room := _transport.selected == 1
	_address.placeholder_text = "Invite code" if public_room else "Host address"
	_address.clear()
	_port.get_parent().visible = not public_room


func _open(create: bool) -> void:
	var address := _address.text.strip_edges()
	if not create and address.is_empty():
		_status.text = "Enter an invite code." if _transport.selected == 1 else "Enter the host address."
		return
	open_requested.emit(create, _transport.selected == 1, _size.get_selected_id(), address, int(_port.value))


func _add_field(parent: VBoxContainer, caption: String, field: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 130
	row.add_child(label)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)


func _button(parent: HBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	parent.add_child(button)
