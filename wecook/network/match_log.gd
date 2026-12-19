extends Node

signal uploaded(match_id: String, success: bool)

const State := preload("res://kitchen/rules/kitchen_state.gd")
const MAX_EVENTS := 256
var enabled := OS.has_feature("android")
var _report := {}
var _start_ms := 0


func begin(id: String, role: String, mode: String, level: int, protocol: int) -> void:
	if not enabled:
		return
	_start_ms = Time.get_ticks_msec()
	_report = {
		"match": id, "role": role, "mode": mode, "level": level + 1,
		"version": ProjectSettings.get_setting("application/config/version"),
		"protocol": protocol, "events": [],
	}


func record(kind: String, actor: int, fields: Dictionary) -> void:
	if _report.is_empty():
		return
	var events: Array = _report.events
	if events.size() >= MAX_EVENTS:
		events.pop_front()
	fields.merge({"kind": kind, "actor": actor, "ms": Time.get_ticks_msec() - _start_ms})
	events.append(fields)


# A single best-effort POST. Switching pages does not destroy this node.
func finish(server: String, state: State) -> void:
	if _report.is_empty():
		return
	var id: String = _report.match
	_report.merge({"score": state.score, "served": state.served, "duration": roundi(state.elapsed * 1000)})
	var body := JSON.stringify(_report)
	_report = {}
	var http := HTTPRequest.new()
	http.timeout = 8
	http.max_redirects = 0
	http.body_size_limit = 1024
	add_child(http)
	http.request_completed.connect(func(result, code, _headers, _body):
		http.queue_free()
		uploaded.emit(id, result == HTTPRequest.RESULT_SUCCESS and code == 204)
	)
	var error := http.request(server + "/relay/v1/wecook/matches", ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if error != OK:
		http.queue_free()
		uploaded.emit(id, false)
