extends Control

signal requested(host: bool, address: String, port: int, level: int)
signal cancelled
signal start_requested

@onready var address: LineEdit = $Card/Address
@onready var port: LineEdit = $Card/Port
@onready var level: OptionButton = $Card/Level
@onready var status: Label = $Card/Status
@onready var host: Button = $Card/Host
@onready var join: Button = $Card/Join
@onready var start: Button = $Card/Start


func _ready() -> void:
	var ips := PackedStringArray()
	for ip in IP.get_local_addresses():
		if "." in ip and ":" not in ip and ip != "127.0.0.1":
			ips.append(ip)
	$Card/IP.text = ",  ".join(ips) if not ips.is_empty() else "127.0.0.1"
	$Card/IP.tooltip_text = $Card/IP.text
	$Card/IP.mouse_filter = Control.MOUSE_FILTER_STOP
	level.add_item("01    Orbital Pier")
	level.add_item("02    Blossom Market")
	host.pressed.connect(_open.bind(true))
	join.pressed.connect(_open.bind(false))
	start.pressed.connect(start_requested.emit)
	$Back.pressed.connect(cancelled.emit)


func connected_to_partner() -> void:
	$Stage/Camera.make_current()
	$Stage.paired = true
	$Seat0/State.text = "Host connected"
	$Seat1/State.text = "Guest connected"
	$Card/Waiting.text = "Kitchen loaded"


func ready_to_start() -> void:
	$Card/Waiting.hide()
	start.show()


func _open(as_host: bool) -> void:
	var ip := address.text.strip_edges()
	var number := port.text.to_int()
	if not port.text.is_valid_int() or number < 1 or number > 65535:
		status.text = "Enter a port from 1 to 65535."
		return
	if not as_host and not ip.is_valid_ip_address():
		status.text = "Enter the host's IP address."
		return
	$Seat0/State.text = "You • Host" if as_host else "Connecting"
	$Seat1/State.text = "Waiting for guest" if as_host else "You • Guest"
	$Card/Waiting.show()
	$Card/Waiting.text = "Waiting for guest..." if as_host else "Connecting..."
	host.hide()
	join.hide()
	address.editable = false
	port.editable = false
	level.disabled = true
	status.text = "Waiting for P2 on UDP port %d…" % number if as_host else "Connecting…"
	requested.emit(as_host, ip, number, level.selected)
