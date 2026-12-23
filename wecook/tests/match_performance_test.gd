extends SceneTree

const Metrics := preload("res://network/match_performance.gd")


func _initialize() -> void:
	var stats := Metrics.new("webrtc_unknown")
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
	log_node._report.performance = stats.data
	assert(JSON.stringify(log_node._report).to_utf8_buffer().size() < 96 * 1024)
	log_node.begin("b".repeat(32), "local", "solo", 0, 18)
	assert(log_node.performance.data.total.frames == 0 and log_node._report.events.is_empty())
	log_node.free()
	print("Match performance tests passed")
	quit()
