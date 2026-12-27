extends RefCounted

# Keep whole-round counters even after the rolling event log wraps.
const WINDOW_MS := 10000
const WINDOW_LIMIT := 60
var data: Dictionary
var _window := {}
var _last_frame := -1
var _last_snapshot := -1
var _next_sample := 0
var _sent := {}
var _received := 0
var _skipped := 0
var input_wait := 0
var start_rejected := 0
var start_skew := 0
var rejected := 0
var max_skew := 0
var _corrections := 0
var _large_corrections := 0
var _max_mm := 0
var _route := "unknown"


func correction(distance: float) -> void:
	_corrections += 1
	_large_corrections += int(distance >= 0.1)
	_max_mm = maxi(_max_mm, roundi(distance * 1000.0))


func observe_route(route: String) -> void:
	if route in ["direct", "turn"]:
		_route = route if _route == "unknown" or _route == route else "mixed"


# The relay strictly validates the JSON schema. Tag summaries as snapshot
# events at settlement so that they survive the rolling event buffer.
func network_summary(role: String) -> Array:
	var events := []
	if role == "host":
		events.append({"result": "input_stats", "seq": rejected, "revision": max_skew,
			"frame": input_wait, "before": start_rejected, "hand": start_skew})
	elif role == "guest":
		events.append({"result": "correction_stats", "seq": _corrections,
			"frame": _large_corrections, "revision": _max_mm})
	if data.route in ["webrtc_unknown", "turn_only"]:
		events.append({"result": "route_" + _route})
	return events


func _init(route: String) -> void:
	data = {"route": route, "fpsCap": Engine.max_fps, "total": _empty(0), "windows": []}


func _empty(start: int) -> Dictionary:
	return {
		"startMs": start, "frameMs": 0, "frames": 0, "maxFrame": 0, "maxFrameAt": 0,
		"over50": 0, "over100": 0, "over250": 0,
		"snapshots": 0, "skipped": 0, "maxGap": 0, "maxGapAt": 0,
		"over150": 0, "over450": 0, "over800": 0,
		"rttSamples": 0, "rttSum": 0, "maxRtt": 0, "maxJitter": 0,
		"lossSamples": 0, "lossSumBp": 0, "maxLossBp": 0,
		"actions": 0, "actionMs": 0, "maxAction": 0, "slowActions": 0,
	}


func _advance(ms: int) -> void:
	if _window.is_empty() or ms >= _window.startMs + WINDOW_MS:
		_window = _empty(ms - ms % WINDOW_MS)
		if data.windows.size() == WINDOW_LIMIT:
			data.windows.pop_front()
		data.windows.append(_window)


func frame(ms: int, paused: bool) -> bool:
	if paused:
		_last_frame = -1
		_last_snapshot = -1
		_sent.clear()
		_received = 0
		_skipped = 0
		return false
	_advance(ms)
	if _last_frame >= 0:
		var elapsed := ms - _last_frame
		for w in [data.total, _window]:
			w.frames += 1
			w.frameMs += elapsed
			if elapsed > w.maxFrame:
				w.maxFrame = elapsed
				w.maxFrameAt = ms
			w.over50 += int(elapsed > 50)
			w.over100 += int(elapsed > 100)
			w.over250 += int(elapsed > 250)
	_last_frame = ms
	if ms < _next_sample:
		return false
	_next_sample = ms + 1000
	return true


func link(rtt: float, jitter: float, guest: bool) -> void:
	# NetLink classifies COMMAND differently on receive. Count only accepted
	# game snapshot sequence gaps, which can also include reordered updates.
	var expected := _received + _skipped
	var loss := float(_skipped) / expected if guest and expected > 0 else -1.0
	_received = 0
	_skipped = 0
	for w in [data.total, _window]:
		if rtt >= 0:
			w.rttSamples += 1
			w.rttSum += roundi(rtt)
			w.maxRtt = maxi(w.maxRtt, roundi(rtt))
			w.maxJitter = maxi(w.maxJitter, roundi(jitter))
		if loss >= 0:
			var bp := roundi(loss * 10000)
			w.lossSamples += 1
			w.lossSumBp += bp
			w.maxLossBp = maxi(w.maxLossBp, bp)


func snapshot(ms: int, skipped: int, paused: bool) -> void:
	if paused:
		_last_snapshot = -1
		return
	_advance(ms)
	_received += 1
	_skipped += skipped
	for w in [data.total, _window]:
		w.snapshots += 1
		w.skipped += skipped
		if _last_snapshot >= 0:
			var gap := ms - _last_snapshot
			if gap > w.maxGap:
				w.maxGap = gap
				w.maxGapAt = ms
			w.over150 += int(gap > 150)
			w.over450 += int(gap > 450)
			w.over800 += int(gap > 800)
	_last_snapshot = ms


func interaction(ms: int, kind: String, request: int) -> void:
	if request <= 0:
		return
	if kind == "send":
		if _sent.size() >= 256:
			_sent.erase(_sent.keys()[0])
		_sent[request] = ms
	elif kind == "action" and _sent.has(request):
		var delay: int = ms - _sent[request]
		_sent.erase(request)
		_advance(ms)
		for w in [data.total, _window]:
			w.actions += 1
			w.actionMs += delay
			w.maxAction = maxi(w.maxAction, delay)
			w.slowActions += int(delay > 220)
