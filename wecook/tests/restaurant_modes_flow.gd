extends SceneTree
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const Day := preload("res://modes/restaurant/rules/day.gd")
const Economy := preload("res://modes/restaurant/rules/economy.gd")
const Store := preload("res://modes/restaurant/game/store.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _run() -> void:
	var players := [Vector2i(0, -2)]
	for duration in [10, 20]:
		var rules := Rules.new(1, "career", 0, 0, 0, 735, "timed", duration)
		var s := rules.s
		var money := 0
		var costs := 0
		for day in range(1, duration + 1):
			s.income = 100 + day
			s.tips = 8
			s.cost += 13
			money += s.income
			costs += s.cost
			Day.finish(s)
			Day.account(s)
			check(s.total_income == money and s.total_cost == costs, "ledger accumulates exactly once day %d" % day)
			if day == duration:
				check(s.phase == "won" and s.pending.is_empty(), "timed limit %d" % duration)
			else:
				check(s.phase == "summary" and s.pending.size() == 3, "daily choice every completed day")
				var card: String = s.pending[0]
				var cash: int = s.money
				check(rules.choose(card, players), "choose actual daily policy")
				var fee := Day.daily_fee(card)
				rules.advance(players)
				check(s.day == day + 1 and s.money == cash - fee and s.cost == fee, "fee belongs to next operating day")
				s.money += 100
		check(s.day == duration, "stops at configured number of days")
	var run := Rules.new(1, "career", 1, 2, 0, 735, "endless", 12)
	var s := run.s
	for day in range(1, 26):
		s.income = 24
		s.cost = 2
		Day.finish(s)
		check(s.phase == "summary", "long-term keeps growing past day 12")
		if not s.pending.is_empty():
			# Prefer a non-placement policy so the test is independent of
			# deliberate furniture purchases and crowding.
			for key in s.pending:
				if run.choose(key, players):
					break
		check(s.pending.is_empty(), "career choice remains usable")
		run.advance(players)
	check(s.day == 26 and s.total_income == 24 * 25 and s.total_cost >= 2 * 25, "long-term ledger retained without a fixed limit")
	var seeded_a := Rules.new(2, "career", 3, 4, 1, 424242, "seeded")
	var seeded_b := Rules.new(2, "career", 3, 4, 1, 424242, "seeded")
	check(seeded_a.s.stations == seeded_b.s.stations and seeded_a.s.offers == seeded_b.s.offers and seeded_a.s.limit == 12, "same seed/config deterministic initial floor and shop")
	var policy := Rules.new(1, "career", 0, 0, 0, 1, "timed", 10).s
	var count: int = Day.count(policy)
	var cost: int = Economy.price(policy, "counter")
	policy.daily = "day_rush"
	check(Day.count(policy) == count + 2 and Day.daily_payout(policy) == 3, "rush tradeoff modifies real demand/payout")
	policy.daily = "day_purchase"
	check(Economy.price(policy, "counter") == cost - 3 and Day.daily_payout(policy) == -1, "purchase tradeoff modifies real cost/payout")
	print("restaurant mode regression: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
	quit(int(failures != 0))
