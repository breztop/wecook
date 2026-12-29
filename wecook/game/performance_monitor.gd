extends CanvasLayer
## Explicitly opt-in device diagnostics. No player identity, room code or input
## data; independent of the authoritative game and the ordinary match log.
const Log := preload("res://network/match_performance.gd")
const REPORT_SECONDS := 30.0
const SAMPLE_SECONDS := 5.0
const MIB := 1048576.0
var enabled := false
var _server := ""
var _context: Callable
var _http: HTTPRequest
var _label: Label
var _elapsed := 0.0
var _display_elapsed := 0.0
var _sample_elapsed := 0.0
var _frames := 0
var _frame_seconds := 0.0
var _worst := 0.0
var _events: Array[Dictionary] = []
var _log: Log
var _suspended := false
var _status := ""
var _last_frame_us := 0

signal uploaded(success: bool, status_code: int)


func _ready() -> void:
	layer = 90
	_label = Label.new()
	_label.name = "PerformanceReadout"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color("#222431"))
	_label.add_theme_constant_override("outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.position = Vector2(22, 132)
	get_viewport().size_changed.connect(_position_overlay)
	add_child(_label)
	_http = HTTPRequest.new()
	_http.timeout = 8
	_http.max_redirects = 0
	_http.body_size_limit = 1024
	add_child(_http)
	_http.request_completed.connect(_uploaded)
	_label.hide()
	set_process(false)


func configure(active: bool, server: String, context: Callable, allow_headless := false) -> void:
	# Test harnesses use a loopback mock receiver; production uses HTTPS only.
	var base := server.trim_suffix("/")
	var valid := base.begins_with("https://") or (allow_headless and base.begins_with("http://127.0.0.1:"))
	var next := active and valid and (allow_headless or DisplayServer.get_name() != "headless")
	if not next or base != _server or next != enabled:
		_http.cancel_request()
		_reset_window()
	_context = context
	_server = base
	enabled = next
	_label.visible = enabled
	set_process(enabled and not _suspended)
	_status = tr("Waiting for first upload") if enabled else ""


func _reset_window() -> void:
	_elapsed = 0.0
	_sample_elapsed = 0.0
	_display_elapsed = 0.0
	_frames = 0
	_frame_seconds = 0.0
	_worst = 0.0
	_events.clear()
	_log = Log.new("local")
	_last_frame_us = 0


static func _mib(value: float) -> int:
	return maxi(0, roundi(value / MIB))


## /proc is our own process only. On unsupported platforms return 0 (unknown),
## not system-wide RAM use or the engine allocator pretending to be RSS.
static func _resident_memory() -> Vector2i:
	if not OS.has_feature("linux") and not OS.has_feature("android"):
		return Vector2i.ZERO
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return Vector2i.ZERO
	var rss := 0
	var peak := 0
	for _i in 100:
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			rss = roundi(float(line.trim_prefix("VmRSS:").strip_edges().split(" ", false)[0]) / 1024.0)
		elif line.begins_with("VmHWM:"):
			peak = roundi(float(line.trim_prefix("VmHWM:").strip_edges().split(" ", false)[0]) / 1024.0)
		if rss > 0 and peak > 0 or f.eof_reached():
			break
	return Vector2i(rss, peak)


func _sample() -> Dictionary:
	var rss := _resident_memory()
	return {
		"fps": float(_frames) / _frame_seconds if _frame_seconds > 0.0 else float(Engine.get_frames_per_second()),
		"frame_ms": 1000.0 * _frame_seconds / maxi(_frames, 1),
		"worst_ms": _worst * 1000.0,
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"rss": rss.x, "rss_peak": rss.y,
		"engine": _mib(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"video": _mib(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"texture": _mib(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		"buffer": _mib(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)),
		"draws": roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"triangles": roundi(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes": roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": roundi(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
	}


static func _memory_text(value: int) -> String:
	return "%dM" % value if value > 0 else "—"


func _draw(s: Dictionary) -> void:
	_label.text = "FPS %.0f  |  %.1fms  |  MAX %.1fms\nCPU %.1fms  PHY %.1fms  |  RSS %s  ENG %s  VRAM %s\nDC %d  ·  TRI %d  |  %s" % [
		s.fps, s.frame_ms, s.worst_ms, s.process_ms, s.physics_ms,
		_memory_text(s.rss), _memory_text(s.engine), _memory_text(s.video),
		s.draws, s.triangles, _status]
	_position_overlay()


func _position_overlay() -> void:
	if _label == null:
		return
	_label.size = _label.get_combined_minimum_size()
	var viewport_size := get_viewport().get_visible_rect().size
	_label.position = Vector2(maxf(18.0, viewport_size.x - _label.size.x - 24.0), 138.0)


func _event(result: String, values: Vector4i, fifth: int) -> Dictionary:
	return {"kind": "snapshot", "actor": 1, "ms": roundi(_elapsed * 1000.0),
		"result": result, "frame": values.x, "revision": values.y,
		"before": values.z, "hand": values.w, "seq": fifth}


func _append(s: Dictionary) -> void:
	_events.append(_event("monitor_frame", Vector4i(roundi(s.fps * 100), roundi(s.frame_ms * 1000), roundi(s.process_ms * 1000), roundi(s.physics_ms * 1000)), roundi(s.worst_ms * 1000)))
	_events.append(_event("monitor_memory", Vector4i(s.rss, s.engine, s.rss_peak, s.video), s.texture))
	_events.append(_event("monitor_render", Vector4i(s.draws, s.triangles, s.nodes, s.resources), s.buffer))


func _process(delta: float) -> void:
	if not enabled or _suspended:
		return
	# Wall time measures actual render stalls even when simulation delta is
	# capped or an offline test uses a fixed timestep.
	var now := Time.get_ticks_usec()
	var elapsed := float(now - _last_frame_us) / 1000000.0 if _last_frame_us > 0 else delta
	_last_frame_us = now
	_sample_step(elapsed)


func _sample_step(delta: float) -> void:
	if not enabled or _suspended or delta <= 0.0:
		return
	_elapsed += delta
	_display_elapsed += delta
	_sample_elapsed += delta
	_frames += 1
	_frame_seconds += delta
	_worst = maxf(_worst, delta)
	_log.frame(roundi(_elapsed * 1000.0), false)
	if _display_elapsed >= 1.0 - 0.000001:
		var sample := _sample()
		_draw(sample)
		if _sample_elapsed >= SAMPLE_SECONDS - 0.000001:
			_append(sample)
			_sample_elapsed = 0.0
		_display_elapsed = 0.0
		_frames = 0
		_frame_seconds = 0.0
		_worst = 0.0
	if _elapsed >= REPORT_SECONDS - 0.000001:
		_send_report()


func _report() -> Dictionary:
	var context: Dictionary = _context.call() if _context.is_valid() else {}
	# Existing relay accepts the match envelope and snapshot event numeric
	# fields. Explicit marker distinguishes diagnostics from real results.
	# All timings in this envelope refer to this independent 30-second window.
	var tag: String = context.get("tag", "menu")
	var mode: String = context.get("mode", "practice")
	_log.data.route = "webrtc_unknown" if mode == "online" else "lan" if mode == "lan" else "local"
	if tag not in ["menu", "map", "kitchen", "restaurant", "local", "duel"]:
		tag = "menu"
	var events: Array[Dictionary] = [{"kind": "snapshot", "actor": 1, "ms": 0, "result": "monitor_v1"},
		{"kind": "snapshot", "actor": 1, "ms": 0, "result": "monitor_" + tag}]
	events.append_array(_events)
	return {"match": Crypto.new().generate_random_bytes(16).hex_encode(),
		"role": context.get("role", "local"), "mode": mode,
		"level": maxi(1, int(context.get("level", 1))),
		"version": ProjectSettings.get_setting("application/config/version"),
		"protocol": context.get("protocol", 29), "score": 0, "served": 0,
		"duration": roundi(_elapsed * 1000.0), "events": events,
		"performance": _log.data}


func _send_report() -> void:
	if not enabled or _suspended:
		return
	var report := _report()
	_reset_window()
	# No backlog, retries, persistent identifiers or latency added to gameplay.
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var error := _http.request(_server + "/relay/v1/wecook/matches",
		["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(report))
	if error != OK:
		_status = tr("Upload failed")
		uploaded.emit(false, 0)


func _uploaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if not enabled:
		return
	var success := result == HTTPRequest.RESULT_SUCCESS and code == 204
	_status = tr("Uploaded") if success else tr("Upload failed") + " (%d)" % code
	uploaded.emit(success, code)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_suspended = true
		_http.cancel_request()
		_reset_window()
		set_process(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_suspended = false
		set_process(enabled)
