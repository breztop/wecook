extends Control

const Session := preload("res://network/network_session.gd")
const Catalog := preload("res://levels/catalog.gd")
const Prompt := preload("res://ui/game_prompt.gd")

signal requested(host: bool, internet: bool, address: String, port: int, code: String, password: String)
signal cancelled
signal enter_requested
signal switch_requested(want_online: bool)
var room: Session
var join_other: Button
var help_prompt: Prompt

@onready var address: LineEdit = $Card/Address
@onready var port: LineEdit = $Card/Port
@onready var status: Label = $Card/Status
@onready var host: Button = $Card/Host
@onready var join: Button = $Card/Join


func _ready() -> void:
	$Back.pressed.connect(cancelled.emit)
	if room.local_room:
		_setup_local()
		return
	$Card/Help.pressed.connect(_help)
	var ips := PackedStringArray()
	for ip in IP.get_local_addresses():
		if "." in ip and ":" not in ip and ip != "127.0.0.1":
			ips.append(ip)
	$Card/IP.text = ",  ".join(ips) if not ips.is_empty() else "127.0.0.1"
	$Card/IP.tooltip_text = $Card/IP.text
	$Card/IP.mouse_filter = Control.MOUSE_FILTER_STOP
	host.pressed.connect(_open.bind(true))
	join.pressed.connect(_open.bind(false))
	_setup_online()


func _help() -> void:
	if is_instance_valid(help_prompt) and help_prompt.visible:
		return
	var dialog := Prompt.new()
	help_prompt = dialog
	dialog.dismiss_on_outside = true
	var message := tr("Choose 2–4 players before hosting. Corner Grill supports four. Co-op and duels require two.") + "\n\n" + (
		tr("Leave PIN blank for a public room.") if online else tr("Enter the host IP and UDP port.")
	)
	add_child(dialog)
	dialog.configure(tr($Heading.text), message, tr("Close"))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.open()


func _open(as_host: bool) -> void:
	if busy:
		return
	var endpoint := address.text.strip_edges()
	var number := port.text.to_int()
	var code := ""
	var pin := ""
	if online:
		code = endpoint.to_upper()
		if not _valid_code(code):
			status.text = "Enter a five-character room code."
			return
		pin = port.text
		for ch in pin:
			if not "0123456789".contains(ch):
				status.text = "Use digits for the PIN."
				return
		address.text = code
		endpoint = server.replace("https://", "wss://") + "/relay/v1/ws"
	else:
		if not port.text.is_valid_int() or number < 1 or number > 65535:
			status.text = "Enter a port from 1 to 65535."
			return
		if not as_host and not endpoint.is_valid_ip_address():
			status.text = "Enter the host's IP address."
			return
	busy = true
	http.cancel_request()
	show_members()
	$Seat0/State.text = "You • Host" if as_host else "Connecting"
	$Card/Waiting.show()
	$Card/Waiting.text = "Waiting for guest..." if as_host else "Connecting..."
	switch_mode.visible = as_host
	join_other.visible = as_host
	for control in [host, join, mode, directory]:
		control.hide()
	tools.get_child(1).hide()
	address.editable = false
	port.editable = false
	status.text = "UDP %d   ·   1 / %d" % [number, room.capacity] if as_host and not online else "Connecting…"
	requested.emit(as_host, online, endpoint, number, code, pin)
	if online:
		port.clear()


var tools: HBoxContainer
var online := true
var server := ""
var rows: VBoxContainer
var directory: Panel
var switch_mode: Button
var busy := false
var mode: OptionButton
var http: HTTPRequest


func _setup_online() -> void:
	tools = HBoxContainer.new()
	rows = VBoxContainer.new()
	directory = Panel.new()
	switch_mode = Button.new()
	join_other = Button.new()
	mode = OptionButton.new()
	http = HTTPRequest.new()
	mode.position = Vector2(172, 24)
	mode.size = Vector2(202, 54)
	mode.add_theme_font_size_override("font_size", 21)
	for size in range(2,5):
		mode.add_item(tr("%d players") % size, size)
	mode.item_selected.connect(func(index):
		room.capacity = mode.get_item_id(index)
		show_members()
	)
	show_members()
	add_child(mode)
	tools.position = Vector2(432, 227)
	add_child(tools)
	for action in ["Copy code", "Paste code"]:
		var button := Button.new()
		button.text = action
		button.theme_type_variation = &"Quiet"
		button.custom_minimum_size = Vector2(171, 52)
		tools.add_child(button)
		if action == "Copy code":
			button.pressed.connect(func():
				DisplayServer.clipboard_set(address.text)
				status.text = "Code copied"
			)
		else:
			button.pressed.connect(func():
				var code := DisplayServer.clipboard_get().strip_edges().to_upper()
				if _valid_code(code):
					address.text = code
				else:
					status.text = "Enter a five-character room code."
			)
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(func():
		if online and not busy and http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			_refresh_rooms(true)
	)
	timer.start(10)
	switch_mode.position = Vector2(1050, 24)
	switch_mode.size = Vector2(200, 54)
	switch_mode.theme_type_variation = &"Paper"
	switch_mode.pressed.connect(func():
		if busy:
			switch_requested.emit(not online)
		else:
			set_online(not online))
	add_child(switch_mode)
	join_other.text = "Join another room"
	join_other.position = Vector2(1050, 88)
	join_other.size = Vector2(200, 50)
	join_other.theme_type_variation = &"Paper"
	join_other.pressed.connect(func(): switch_requested.emit(online))
	add_child(join_other)
	join_other.hide()
	directory.position = Vector2(906, 148)
	directory.size = Vector2(350, 356)
	directory.theme_type_variation = &"DialogPanel"
	add_child(directory)
	var heading := Label.new()
	heading.text = tr("Public rooms")
	heading.theme_type_variation = &"Display"
	heading.add_theme_font_size_override("font_size", 26)
	heading.position = Vector2(20, 18)
	heading.size = Vector2(212, 52)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	directory.add_child(heading)
	var refresh := Button.new()
	refresh.text = tr("Refresh")
	refresh.theme_type_variation = &"Quiet"
	refresh.add_theme_font_size_override("font_size", 19)
	refresh.position = Vector2(232, 18)
	refresh.size = Vector2(98, 52)
	refresh.pressed.connect(_refresh_rooms)
	directory.add_child(refresh)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(18, 80)
	scroll.size = Vector2(314, 256)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_theme_constant_override("separation", 9)
	directory.add_child(scroll)
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(rows)
	http.timeout = 6
	http.body_size_limit = 65536
	add_child(http)
	http.request_completed.connect(_rooms_received)
	address.text_submitted.connect(func(_text): _open(false))
	port.text_changed.connect(_privacy)
	port.text_submitted.connect(func(_text): _open(false))
	set_online(online)


func _setup_local() -> void:
	$Heading.text = "Local play"
	$Card/Local.text = "Players"
	$Card/Help.hide()
	$Card/AddressLabel.hide()
	$Card/PortLabel.hide()
	address.hide()
	port.hide()
	host.text = "Add player"
	join.text = "Remove player"
	for button in [host, join]:
		button.add_theme_font_size_override("font_size", 22)
	host.position.y = 122
	join.position.y = 122
	host.pressed.connect(room.change_local_players.bind(1))
	join.pressed.connect(room.change_local_players.bind(-1))
	var enter := Button.new()
	enter.name = "EnterWorld"
	enter.text = "Enter world map"
	enter.position = Vector2(30, 277)
	enter.size = Vector2(420, 70)
	enter.add_theme_font_size_override("font_size", 25)
	enter.pressed.connect(enter_requested.emit)
	$Card.add_child(enter)
	show_members()


func default_create() -> void:
	if not room.local_room and not busy:
		_open(true)


# Display real seats only. Additional cards are instantiated when a peer
# (or a local player) takes that seat, rather than reserving empty panels.
func show_members() -> void:
	var members := room.members
	var count := members.size()
	var occupancy := "%d / %d" % [count, room.capacity]
	if room.local_room:
		host.disabled = count == room.capacity
		join.disabled = count <= 1
		$Card/IP.text = occupancy
		status.text = tr("Choose a kitchen that supports your room size.")
	else:
		status.text = occupancy
	for i in range(4):
		var seat := get_node_or_null("Seat%d" % i) as Panel
		var present := i + 1 in members.values()
		if seat == null and present:
			seat = $Seat1.duplicate() as Panel
			seat.name = "Seat%d" % i
			seat.position = Vector2(90 if i == 2 else 955, 616)
			seat.get_node("Player").text = "P%d" % (i + 1)
			add_child(seat)
		if seat == null:
			continue
		seat.visible = present
		if present:
			seat.get_node("State").text = tr("Local player" if room.local_room else ("Host" if i == 0 else "Connected"))


func _update_titles() -> void:
	mode.visible = not busy
	mode.theme_type_variation = &""
	switch_mode.text = "LAN" if online else "Online"
	$Heading.text = "Online" if online else "LAN"


func set_online(value: bool) -> void:
	online = value
	tools.visible = online
	http.cancel_request()
	_update_titles()
	$Card/Local.text = "ROOM" if online else "YOUR IP"
	if not online:
		$Card/IP.text = $Card/IP.tooltip_text
	directory.visible = online
	$Card/AddressLabel.text = "ROOM CODE" if online else "HOST IP TO JOIN"
	$Card/PortLabel.text = "PIN" if online else "PORT"
	address.max_length = 5 if online else 45
	address.select_all_on_focus = true
	address.text = _random_code() if online else ""
	address.placeholder_text = "AB123" if online else "192.168.1.10"
	port.secret = online
	port.max_length = 12 if online else 5
	port.text = "" if online else "27200"
	_privacy(port.text)
	port.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	status.text = ""
	if online:
		_refresh_rooms()


func _privacy(pin: String) -> void:
	if online and not busy:
		$Card/IP.text = "Private" if pin else "Public"


func _refresh_rooms(background := false) -> void:
	http.cancel_request()
	if not background:
		for child in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		var loading := Label.new()
		loading.text = tr("Loading rooms…")
		loading.custom_minimum_size.y = 64
		loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(loading)
	var game := "wecook"
	if NLTransportWebRTC.list_rooms(http, server + "/relay", game, Session.VERSION) != OK:
		_rooms_received(-1, 0, [], PackedByteArray())


func _rooms_received(_result, response, _headers, body: PackedByteArray) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var data = JSON.parse_string(body.get_string_from_utf8()) if response == 200 else null
	if not data is Array or data.is_empty():
		var label := Label.new()
		label.text = tr("No rooms yet" if data is Array else "Server unavailable")
		label.custom_minimum_size.y = 64
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
		return
	for entry in data:
		if not entry is Dictionary or not entry.get("room") is String or not entry.get("level") is float or entry.level != floor(entry.level) or entry.level < 0 or entry.level >= Catalog.NAMES.size():
			continue
		var item := Button.new()
		item.theme_type_variation = &"Paper"
		item.add_theme_font_size_override("font_size", 22)
		item.custom_minimum_size.y = 70
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.text = str(entry.room)
		item.icon = preload("res://assets/ui/icons/duo.svg")
		item.add_theme_constant_override("icon_max_width", 30)
		var count := Label.new()
		var raw_count = entry.get("players")
		var valid_count: bool = (raw_count is int or raw_count is float) and raw_count == floor(raw_count) and int(raw_count) in [2, 3, 4]
		count.text = tr("%d players") % int(raw_count) if valid_count else "›"
		item.add_child(count)
		count.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		count.offset_left = -138
		count.offset_right = -16
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.add_theme_font_size_override("font_size", 17)
		count.add_theme_color_override("font_color", Color("#00797a"))
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.pressed.connect(_select_room.bind(entry.room))
		rows.add_child(item)


func _select_room(code: String) -> void:
	address.text = code
	port.clear()
	_open(false)


func _valid_code(code: String) -> bool:
	for letter in code:
		if letter not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			return false
	return code.length() == 5


func allocated(code: String) -> void:
	$Card/Waiting.text = "Waiting for guest…"
	status.text = tr("Room  %s") % code

func _random_code() -> String:
	const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for i in 5:
		code += ALPHABET[randi_range(0, ALPHABET.length() - 1)]
	return code
