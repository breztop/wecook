extends Node

signal uploaded(match_id: String, success: bool)

const State := preload("res://kitchen/rules/kitchen_state.gd")
const PerformanceLog := preload("res://network/match_performance.gd")
var performance: PerformanceLog
const MAX_EVENTS := 256
# Keep automated headless runs out of playtest data unless they opt in.
var enabled := DisplayServer.get_name() != "headless"
var _report := {}
var _start_ms := 0


func begin(id: String, role: String, mode: String, level: int, protocol: int, turn_only := false) -> void:
	if not enabled:
		return
	_start_ms = Time.get_ticks_msec()
	var route := "local" if role == "local" else "lan"
	if mode == "online":
		route = "turn_only" if turn_only else "webrtc_unknown"
	performance = PerformanceLog.new(route)
	_report = {
		"match": id, "role": role, "mode": mode, "level": level + 1,
		"version": ProjectSettings.get_setting("application/config/version"),
		"protocol": protocol, "events": [], "performance": performance.data,
	}


func record(kind: String, actor: int, fields: Dictionary) -> void:
	if _report.is_empty():
		return
	var events: Array = _report.events
	if events.size() >= MAX_EVENTS:
		events.pop_front()
	fields.merge({"kind": kind, "actor": actor, "ms": Time.get_ticks_msec() - _start_ms})
	events.append(fields)
	performance.interaction(fields.ms, kind, fields.get("request", 0))


func frame(paused: bool) -> bool:
	return performance != null and performance.frame(Time.get_ticks_msec() - _start_ms, paused)


func snapshot(skipped: int, paused: bool) -> void:
	if performance != null:
		performance.snapshot(Time.get_ticks_msec() - _start_ms, skipped, paused)


func _take_report(state: State) -> Dictionary:
	if _report.is_empty():
		return {}
	for summary in performance.network_summary(_report.role):
		record("snapshot", 2, summary)
	_report.merge({"score": state.score, "served": state.served, "duration": roundi(state.elapsed * 1000)})
	var report := _report
	_report = {}
	performance = null
	return report


# A single best-effort POST. Switching pages does not destroy this node.
func finish(server: String, state: State) -> void:
	var report := _take_report(state)
	if report.is_empty():
		return
	var id: String = report.match
	var body := JSON.stringify(report)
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
