extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Rules := State.Rules
const DURATIONS := [300, 600, 900]
const DURATION := 300
const INTERVAL := Rules.DEFAULT_DUEL_INTERVAL
const TICKETS := 37 # Default 5-minute timetable, kept for old callers.
const LIFETIME := Rules.DEFAULT_DUEL_LIFETIME
const COUNTDOWN := 3

# Host first, guest second. Public reports contain only these counters.
enum Stat { SCORE, SERVED, MISSED, STREAK, PENALTY, COUNT }
var totals := PackedInt32Array()
var forfeited := 0 # 1 = host, 2 = guest
var ticks := 0
var duration_seconds := DURATION


func _init(seconds := DURATION) -> void:
	duration_seconds = seconds if valid_duration(seconds) else DURATION


static func valid_duration(seconds: int) -> bool:
	return seconds in DURATIONS


static func ticket_count(seconds: int, interval := INTERVAL) -> int:
	# Leave a short final preparation window, no ticket at the closing bell.
	return maxi(1, floori(float(seconds - 12) / maxi(1,interval)) + 1)


static func rules_for(source: Rules, seconds := DURATION) -> Rules:
	var rules := source.duplicate() as Rules
	rules.duration = seconds if valid_duration(seconds) else DURATION
	rules.ticket_lifetime = source.duel_ticket_lifetime
	rules.fixed_schedule = true
	rules.round_ends = PackedInt32Array()
	rules.order_schedule = []
	for i in ticket_count(int(rules.duration),source.duel_interval):
		var dish := source.order_schedule[i % source.order_schedule.size()].y
		rules.order_schedule.append(Vector2i(i * source.duel_interval, dish))
	return rules


# Derive both elapsed times from the same integer tick, including the bell.
func next_step(previous: float) -> float:
	ticks += 1
	return minf(duration_seconds, float(ticks) / Engine.physics_ticks_per_second) - previous


static func stats_for(state: State) -> PackedInt32Array:
	return PackedInt32Array([state.score, state.served, state.missed,
		state.best_streak, state.late_deductions])


## Trusted-friend score reports, not an anti-cheat proof. Bound values by
## legitimate local rules so malformed or nonsensical packets are ignored.
static func valid_stats(stats: PackedInt32Array, rules: Rules, prior := PackedInt32Array()) -> bool:
	if stats.size() != Stat.COUNT or rules == null:
		return false
	for value in stats:
		if value < 0:
			return false
	var served := stats[Stat.SERVED]
	var missed := stats[Stat.MISSED]
	if served + missed > rules.order_schedule.size() or stats[Stat.STREAK] > served:
		return false
	var max_award := 0
	for recipe in rules.recipes:
		max_award = maxi(max_award, rules.award(recipe.points, rules.order_schedule.size()))
	if stats[Stat.PENALTY] > missed * rules.expiry_penalty or stats[Stat.SCORE] + stats[Stat.PENALTY] > served * max_award:
		return false
	if prior.size() == Stat.COUNT:
		for i in range(1, Stat.COUNT):
			if stats[i] < prior[i]:
				return false
	return true


func settle(host: State, guest: State, quit_side: int) -> void:
	settle_stats(stats_for(host), stats_for(guest), quit_side)


func settle_stats(host: PackedInt32Array, guest: PackedInt32Array, quit_side: int) -> void:
	forfeited = quit_side
	totals = host.duplicate()
	totals.append_array(guest)


func winner() -> int:
	if forfeited:
		return 3 - forfeited
	if totals.size() != 2 * Stat.COUNT:
		return 0
	var gap := totals[0] - totals[Stat.COUNT]
	return 0 if gap == 0 else (1 if gap > 0 else 2)
