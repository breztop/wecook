extends SceneTree

const Match := preload("res://modes/versus/versus_match.gd")
const Catalog := preload("res://levels/catalog.gd")

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var source = Catalog.rules(0)
	for seconds in Match.DURATIONS:
		var a := Match.rules_for(source, seconds)
		var b := Match.rules_for(source, seconds)
		assert(a != b and a != source and a.validation_error().is_empty())
		assert(a.duration == seconds and a.fixed_schedule)
		assert(a.order_schedule == b.order_schedule and a.order_schedule.size() == Match.ticket_count(seconds))
		assert(a.order_schedule[0].x == 0 and a.order_schedule[-1].x < seconds)
		for i in a.order_schedule.size():
			assert(a.order_schedule[i] == Vector2i(i * Match.INTERVAL, source.order_schedule[i % source.order_schedule.size()].y))
		var duel := Match.new(seconds)
		duel.ticks = seconds * Engine.physics_ticks_per_second - 1
		var before: float = seconds - 1.0 / Engine.physics_ticks_per_second
		assert(is_equal_approx(before + duel.next_step(before), float(seconds)))
		var ok := PackedInt32Array([100, 1, 0, 1, 0])
		assert(Match.valid_stats(ok, a))
		assert(not Match.valid_stats(PackedInt32Array([1000000, 1, 0, 1, 0]), a))
		assert(not Match.valid_stats(PackedInt32Array([-1, 1, 0, 1, 0]), a))
		assert(not Match.valid_stats(PackedInt32Array([0, 0, 0, 0, 0]), a, ok))
		assert(not Match.valid_stats(PackedInt32Array([100, Match.ticket_count(seconds)+1, 0, 1, 0]), a))
		duel.settle_stats(ok, ok, 0)
		assert(duel.winner() == 0 and duel.totals.size() == Match.Stat.COUNT * 2)
		print(seconds, " seconds: ", a.order_schedule.size(), " equal tickets")
	assert(not Match.valid_duration(180) and not Match.valid_duration(301))
	print("Versus timetable and public counter checks passed")
	quit()
