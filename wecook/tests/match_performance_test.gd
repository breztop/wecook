extends SceneTree

const Metrics := preload("res://network/match_performance.gd")
const InputTracker := preload("res://network/input_tracker.gd")


func _test_input_gate() -> void:
	var source := NLInputSync.new(NLInputSync.default_schema())
	var host := InputTracker.new(source.schema)
	source.record_local(45, [0, -1])
	assert(not host.on_packet(source.build_packet(45), 2, 100))
	assert(host.rejected == 1 and host.max_skew == -55)
	assert(not host.ready_for_round(2, 100, -1, 1200))
	source.record_local(81, [0, 0])
	assert(host.on_packet(source.build_packet(81), 2, 101))
	assert(not host.ready_for_round(2, 101, -1, 10))
	assert(host.ready_for_round(2, 101, -1, 1000))
	assert(not host.ready_for_round(2, 101, 81, 1000))
	assert(not host.ready_for_round(2, 120, -1, 1000))
	source.record_local(102, [0, 0])
	assert(host.on_packet(source.build_packet(102), 2, 103))
	assert(host.ready_for_round(2, 103, 81, 5))
	host.clear_stats()
	assert(host.rejected == 0 and host.latest_tick_for(2) == 102)
	host.reset()
	assert(host.latest_tick_for(2) == -1)


func _initialize() -> void:
	_test_input_gate()
	var stats := Metrics.new("webrtc_unknown")
	assert(stats.network_summary("guest")[1].result == "route_unknown")
	stats.observe_route("direct")
	stats.observe_route("unknown")
	assert(stats.network_summary("host")[1].result == "route_direct")
	stats.observe_route("turn")
	stats.observe_route("turn")
	stats.correction(0.012)
	stats.correction(0.153)
	var guest := stats.network_summary("guest")
	assert(guest[1].result == "route_mixed")
	assert(guest[0].seq == 2 and guest[0].frame == 1 and guest[0].revision == 153)
	assert(Metrics.new("local").network_summary("local").is_empty())
	var total: Dictionary = stats.data.total
	assert(stats.frame(0, false))
	stats.link(-1, -1, true)
	assert(total.rttSamples == 0 and total.lossSamples == 0)
	assert(not stats.frame(16, false))
	stats.snapshot(16, 0, false)
	stats.frame(469, false)
	stats.snapshot(469, 6, false)
	assert(total.frames == 2 and total.frameMs == 469 and total.maxFrame == 453)
	assert(total.over250 == 1 and total.maxGap == 453 and total.over450 == 1)
	assert(total.skipped == 6 and total.over800 == 0)
	stats.interaction(490, "send", 9)
	stats.interaction(711, "action", 9)
	stats.interaction(712, "action", 9)
	assert(total.actions == 1 and total.slowActions == 1 and total.actionMs == 221)
	stats.frame(750, true)
	assert(stats.frame(12000, false))
	stats.snapshot(12000, 0, false)
	stats.snapshot(12050, 2, false)
	stats.link(81, 10, true)
	assert(total.maxFrame == 453 and total.maxGap == 453)
	assert(total.maxLossBp == 5000 and total.maxRtt == 81 and total.maxJitter == 10)
	for i in range(2, 61):
		stats.frame(i * 10000, false)
	assert(stats.data.windows.size() == 60 and stats.data.windows[0].startMs == 10000)
	assert(total.over450 == 1 and total.frames == 61)
	var log_node := preload("res://network/match_log.gd").new()
	log_node.enabled = true
	log_node.begin("a".repeat(32), "guest", "online", 43, 18)
	for i in 300:
		log_node.record("send", 2, {"request": i + 1, "seq": i, "station": "work_12",
			"x": -2.345, "z": 4.123, "revision": -1, "hand": 61, "down": true})
	assert(log_node._report.events.size() == 256)
	log_node.performance = stats
	log_node._report.performance = stats.data
	var state := log_node.State.new(preload("res://levels/level_01/level_01.tres"))
	var report := log_node._take_report(state)
	assert(report.events.size() == 256)
	assert(report.events[-2].result == "correction_stats" and report.events[-1].result == "route_mixed")
	assert(JSON.stringify(report).to_utf8_buffer().size() < 96 * 1024)
	assert(log_node._take_report(state).is_empty() and log_node.performance == null)
	log_node.begin("c".repeat(32), "host", "lan", 0, 27)
	log_node.performance.input_wait = 380
	log_node.performance.start_rejected = 25
	log_node.performance.start_skew = -62
	var input: Dictionary = log_node._take_report(state).events[0]
	assert(input.result == "input_stats" and input.frame == 380 and input.before == 25 and input.hand == -62)
	log_node.begin("b".repeat(32), "local", "solo", 0, 18)
	assert(log_node.performance.data.total.frames == 0 and log_node._report.events.is_empty())
	log_node.free()
	print("Match performance tests passed")
	quit()
