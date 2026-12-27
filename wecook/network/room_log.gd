extends RefCounted

# Never log room codes, credentials, addresses or raw errors from signaling.
var _start := 0
var _stage := ""
var _role := ""
var _mode := ""
var _route := ""
var _protocol := 0


func begin(host: bool, online: bool, protocol: int) -> void:
	_start = Time.get_ticks_msec()
	_role = "host" if host else "guest"
	_mode = "online" if online else "lan"
	_protocol = protocol
	_route = "unknown" if online else "lan"
	event("create" if host else "join")


func route(value: String) -> void:
	if value != _route:
		_route = value
		event("route", {}, false)


func event(name: String, fields := {}, advance := true) -> void:
	var entry := {"event": name, "role": _role, "mode": _mode, "protocol": _protocol,
		"ms": Time.get_ticks_msec() - _start, "stage": _stage, "route": _route}
	entry.merge(fields)
	print("WECOOK_ROOM ", JSON.stringify(entry))
	if advance:
		_stage = name


func end(reason: String) -> void:
	if _stage:
		event("close", {"reason": reason})
		_stage = ""


static func selected_route(peer: MultiplayerPeer, id: int) -> String:
	if not peer is WebRTCMultiplayerPeer or not peer.has_peer(id):
		return "unknown"
	var connection: Object = peer.get_peer(id).get("connection")
	if connection and connection.has_method("get_selected_route"):
		var value: String = connection.call("get_selected_route")
		if value in ["direct", "turn"]:
			return value
	return "unknown"
