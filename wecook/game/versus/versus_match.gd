extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Rules := State.Rules
const DURATION := 180
const INTERVAL := 8
const TICKETS := 22
const LIFETIME := 32
const COUNTDOWN := 3

# Host first, guest second. Only the final result includes service statistics.
enum Stat { SCORE, SERVED, MISSED, STREAK, PENALTY, COUNT }
var totals := PackedInt32Array()
var forfeited := 0 # 1 = host, 2 = guest
var ticks := 0


static func rules_for(source: Rules) -> Rules:
	var rules := source.duplicate() as Rules
	rules.duration = DURATION
	rules.ticket_lifetime = LIFETIME
	rules.fixed_schedule = true
	rules.order_schedule = []
	for i in TICKETS:
		var dish := source.order_schedule[i % source.order_schedule.size()].y
		rules.order_schedule.append(Vector2i(i * INTERVAL, dish))
	return rules


# Derive both elapsed times from the same integer tick, including the bell.
func next_step(previous: float) -> float:
	ticks += 1
	return minf(DURATION, float(ticks) / Engine.physics_ticks_per_second) - previous


func settle(host: State, guest: State, quit_side: int) -> void:
	forfeited = quit_side
	for state: State in [host, guest]:
		totals.append_array(PackedInt32Array([state.score, state.served, state.missed,
			state.best_streak, state.late_deductions]))


func winner() -> int:
	if forfeited:
		return 3 - forfeited
	var gap := totals[0] - totals[Stat.COUNT]
	return 0 if gap == 0 else (1 if gap > 0 else 2)
