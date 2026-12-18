extends ColorRect

signal requested(host: bool, address: String, port: int, level: int)
signal cancelled
signal start_requested

var address := LineEdit.new()
var port := LineEdit.new()
var level := OptionButton.new()
var status := Label.new()
var host := Button.new()
var join := Button.new()
var start := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#101c32")
	theme = preload("res://ui/moon_dock_theme.tres")
	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	box.position = Vector2(305, 118)
	box.size = Vector2(670, 484)
	box.add_theme_constant_override("separation", 14)
	var heading := Label.new()
	heading.text = "wecook    /    LAN co-op"
	heading.add_theme_font_size_override("font_size", 32)
	box.add_child(heading)
	var ips := PackedStringArray()
	for ip in IP.get_local_addresses():
		if "." in ip and ":" not in ip and ip != "127.0.0.1":
			ips.append(ip)
	var info := Label.new()
	info.text = "Your IP    " + (",  ".join(ips) if not ips.is_empty() else "127.0.0.1")
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(info)
	level.add_item("Host level    /    01   First Shift")
	level.add_item("Host level    /    02   Relay Shift")
	box.add_child(level)
	var row := HBoxContainer.new()
	box.add_child(row)
	address.placeholder_text = "Host IP to join"
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(address)
	port.text = "27200"
	port.placeholder_text = "Port"
	port.custom_minimum_size.x = 130
	row.add_child(port)
	status.custom_minimum_size.y = 58
	status.autowrap_mode = TextServer.AUTOWRAP_WORD
	status.modulate = Color("#8ef1d8")
	box.add_child(status)
	var back := Button.new()
	for button in [host, join, start, back]:
		box.add_child(button)
		button.custom_minimum_size.y = 42
		button.focus_mode = Control.FOCUS_NONE
	host.text = "Host game"
	join.text = "Join game"
	start.text = "Start shift"
	start.hide()
	back.text = "Back to home"
	host.pressed.connect(_open.bind(true))
	join.pressed.connect(_open.bind(false))
	start.pressed.connect(start_requested.emit)
	back.pressed.connect(cancelled.emit)


func _open(as_host: bool) -> void:
	var ip := address.text.strip_edges()
	var number := port.text.to_int()
	if not port.text.is_valid_int() or number < 1 or number > 65535:
		status.text = "Enter a port from 1 to 65535."
		return
	if not as_host and not ip.is_valid_ip_address():
		status.text = "Enter the host's IP address."
		return
	host.hide()
	join.hide()
	address.editable = false
	port.editable = false
	level.disabled = true
	status.text = "Waiting for P2 on UDP port %d…" % number if as_host else "Connecting…"
	requested.emit(as_host, ip, number, level.selected)
