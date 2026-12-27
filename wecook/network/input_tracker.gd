extends NLInputSync

# Observe NetLink's actual accept/reject decision. A sequence hole can also
# indicate reordering, so never use it to estimate rejected packets.
var rejected := 0
var max_skew := 0


func ready_for_round(peer: int, host_tick: int, previous: int, wait_ms: int) -> bool:
	var latest := latest_tick_for(peer)
	var skew := absi(latest - host_tick)
	if latest <= previous or skew > REMOTE_HISTORY:
		return false
	# NLClock jumps when drift exceeds 8 ticks. Give the default 500 ms
	# sync loop two samples before tolerating sustained high latency.
	return skew <= 8 or wait_ms >= 1000


func on_packet(bytes: PackedByteArray, sender: int, host_tick: int = -1) -> bool:
	if super.on_packet(bytes, sender, host_tick):
		return true
	rejected += 1
	var reader := NLBitReader.new(bytes)
	var newest := reader.read_varint()
	if not reader.error() and host_tick >= 0:
		var skew := newest - host_tick
		if absi(skew) > absi(max_skew):
			max_skew = skew
	return false


func clear_stats() -> void:
	rejected = 0
	max_skew = 0


func reset() -> void:
	super.reset()
	clear_stats()
