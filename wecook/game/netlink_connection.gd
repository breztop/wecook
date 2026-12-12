extends Node

signal ready_to_join
signal invite_ready(code: String)
signal peer_departed(peer: int)
signal failed(reason: String)

const ROOM_PLAYING := 4
const ROOM_ENDED := 5

var _network: Node
var _public_room := false
var _hosting := false


func _ready() -> void:
	_network = get_node_or_null("/root/NLNetwork")
	if _network == null or not _network.has_signal("coop_state_changed"):
		_network = null
		return
	_network.connect("session_started", _on_session_started, CONNECT_DEFERRED)
	_network.connect("peer_left", peer_departed.emit, CONNECT_DEFERRED)
	_network.connect("peer_timed_out", peer_departed.emit, CONNECT_DEFERRED)
	_network.connect("session_failed", failed.emit, CONNECT_DEFERRED)
	_network.connect("reconnecting", _on_reconnecting, CONNECT_DEFERRED)
	_network.connect("room_code_ready", invite_ready.emit, CONNECT_DEFERRED)
	_network.connect("coop_state_changed", _on_room_state, CONNECT_DEFERRED)


func available() -> bool:
	return _network != null


func signal_url() -> String:
	var override := OS.get_environment("WECOOK_SIGNAL_URL").strip_edges()
	return override if not override.is_empty() else str(ProjectSettings.get_setting("wecook/online/signal_url", ""))


func open(hosting: bool, public_room: bool, players: int, address: String, port: int) -> String:
	_hosting = hosting
	_public_room = public_room
	if public_room:
		return _network.host_room(signal_url(), players) if hosting else _network.join_room(signal_url(), address)
	return _network.host(&"enet", port, players - 1) if hosting else _network.join(address, port)


func close() -> void:
	_network.leave()


func is_public_ready() -> bool:
	return _public_room and _network.get("coop_state") == ROOM_PLAYING


func _on_session_started(_is_host: bool) -> void:
	if not _public_room:
		ready_to_join.emit()


func _on_room_state(state: int, reason: String) -> void:
	if not _public_room:
		return
	if state == ROOM_PLAYING:
		ready_to_join.emit()
	elif state == ROOM_ENDED:
		failed.emit(reason if not reason.is_empty() else "Public room disconnected.")


func _on_reconnecting(_attempt: int, _delay: float) -> void:
	if not _hosting:
		failed.emit("Lost connection to the host.")
