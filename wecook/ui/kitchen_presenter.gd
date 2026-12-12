extends RefCounted

## Turns one kitchen snapshot into the strings and rows each page prints. Pages
## never read rules or state directly, so every wording decision stays here.

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Record := preload("res://game/kitchen_record.gd")
const Coach := preload("res://ui/kitchen_coach.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const OrderCard := preload("res://ui/order_card.gd")
const ShiftResult := preload("res://ui/shift_result.gd")
const PracticeResult := preload("res://ui/practice_result.gd")

const SHIFT_GUIDE := "Read the tickets, build the dish on a plate, then serve it at the hatch."
## Matches COLORS in actors/kitchen_player.gd so a seat keeps its colour everywhere.
const SEAT_COLORS := [Color("#8ef1d8"), Color("#a7c4ff"), Color("#ffc374"), Color("#efa7e9")]
const URGENT_SECONDS := 8.0

var _coach := Coach.new()


func hud_view(state: State, focused: Dictionary[int, StringName], paused: bool,
		co_op: bool, online_seat := 0) -> HUD.View:
	var view := HUD.View.new()
	var remaining := maxi(0, ceili(state.time_left()))
	view.clock = "Untimed" if state.practice else "%02d:%02d" % [floori(remaining / 60.0), remaining % 60]
	view.clock_urgent = not state.practice and remaining < 15
	view.score = "Practice" if state.practice else "%d" % state.score
	view.stars = "" if state.practice else _stars(state.stars())
	view.supply = "Plates %d clean · %d to wash" % [state.clean_plates, state.dirty_plates]
	view.goals = "Deliver 1 dish, then wash its plate" if state.practice else (
		"Clear %d/%d · %d pts" % [
			mini(state.served, state.rules.minimum_deliveries),
			state.rules.minimum_deliveries,
			state.rules.star_scores.x,
		])
	view.controls = _controls(state.practice, co_op, online_seat)
	view.empty_orders = "Service complete" if state.phase == State.Phase.FINISHED else "Waiting for orders"

	var matching: Dictionary[int, bool] = {}
	for seat in state.hands.keys():
		var index := state.matching_order(state.held_item(seat))
		if index >= 0:
			matching[index] = true
	for index in state.orders.size():
		var order := state.orders[index]
		var ticket := OrderCard.View.new()
		ticket.dish = order.recipe.title
		ticket.ingredients = state.rules.recipe_line(order.recipe)
		ticket.components = state.rules.recipe_mask(order.recipe)
		ticket.recipe_index = state.rules.recipes.find(order.recipe)
		ticket.can_serve = matching.has(index)
		if not state.practice:
			var time_left := order.expires_at - state.shift_time
			ticket.seconds = maxi(0, ceili(time_left))
			ticket.urgent = time_left <= URGENT_SECONDS
			ticket.fraction = clampf(time_left / state.rules.ticket_lifetime, 0.0, 1.0)
		view.tickets.append(ticket)

	var seats := state.hands.keys()
	seats.sort()
	for seat in seats:
		var seat_view := HUD.SeatView.new()
		seat_view.seat = seat
		seat_view.item = state.short_name(state.held_item(seat))
		seat_view.color = SEAT_COLORS[(seat - 1) % SEAT_COLORS.size()]
		view.seats.append(seat_view)

	view.coach = _coach_text(state, focused, paused, co_op, online_seat)
	return view


func shift_result_view(state: State, best_score: int, roster_changed := false) -> ShiftResult.View:
	var view := ShiftResult.View.new()
	view.title = shift_title(state)
	view.score = "%d" % state.score
	view.stars = _stars(state.stars())
	view.cleared = state.stars() > 0
	view.verdict = _verdict(state)
	view.best = "Best %d pts" % best_score
	if roster_changed:
		view.best += " · team changed, best not saved"
	view.rows.append(_row("Served", "%d of %d" % [state.served, state.rules.order_schedule.size()], true))
	view.rows.append(_row("Expired", "%d" % state.missed, state.missed > 0))
	view.rows.append(_row("Still open at the bell", "%d" % state.unserved, state.unserved > 0))
	view.rows.append(_row("Best streak", "%d" % state.best_streak))
	view.rows.append(_row("Plates washed", "%d" % state.plates_washed))
	view.rows.append(_row("Wasted · burned / discarded", "%d / %d" % [state.food_burned, state.food_discarded]))
	view.rows.append(_row("Late penalty", "−%d" % state.late_deductions if state.late_deductions > 0 else "0",
		state.late_deductions > 0))
	return view


func practice_result_view(state: State) -> PracticeResult.View:
	var view := PracticeResult.View.new()
	view.title = "Practice complete"
	view.note = "Practice is untimed. A scored shift adds expiring tickets, star targets and a streak bonus."
	view.rows.append(_row("Tickets served", "%d" % state.served, true))
	view.rows.append(_row("Plates washed", "%d" % state.plates_washed, true))
	view.rows.append(_row("Food burned", "%d" % state.food_burned))
	view.rows.append(_row("Food discarded", "%d" % state.food_discarded))
	return view


func level_goal(rules: State.Rules) -> String:
	return "Serve %d dishes  ·  %d pts to clear  ·  %ds shift" % [
		rules.minimum_deliveries, rules.star_scores.x, roundi(rules.duration),
	]


func briefing(rules: State.Rules) -> String:
	var lines: Array[String] = []
	lines.append("Serve at least %d dishes and earn %d points." % [rules.minimum_deliveries, rules.star_scores.x])
	for recipe in rules.recipes:
		lines.append("• %s — %s" % [recipe.title, rules.recipe_line(recipe)])
	if rules.start_on_first_serve:
		lines.append("The clock starts once the first dish goes out.")
	lines.append("Try the untimed practice to learn the stations.")
	return "\n".join(lines)


func best_scores(records: Record) -> String:
	return "Solo best  %d pts %s     Co-op best  %d pts %s" % [
		records.score(false), _stars(records.stars(false)), records.score(true), _stars(records.stars(true)),
	]


func shift_title(state: State) -> String:
	return "Shift cleared" if state.stars() > 0 else "Target missed"


## Spells out what the shift still owed when the bell rang.
func _verdict(state: State) -> String:
	var stars := state.stars()
	if stars > 0:
		if stars == 3:
			return "All three stars earned."
		return "Target met. Next star at %d pts." % state.rules.star_scores[mini(stars, 2)]
	var missing_dishes := maxi(0, state.rules.minimum_deliveries - state.served)
	var missing_points := maxi(0, state.rules.star_scores.x - state.score)
	var parts: Array[String] = []
	if missing_points > 0:
		parts.append("%d pts" % missing_points)
	if missing_dishes > 0:
		parts.append("%d more %s" % [missing_dishes, "dish" if missing_dishes == 1 else "dishes"])
	if parts.is_empty():
		return "Target met, but no star was awarded."
	return "Still short: " + " · ".join(parts)


func _row(label: String, value: String, accent := false) -> Dictionary:
	return {"label": label, "value": value, "accent": accent}


func _controls(practice: bool, co_op: bool, online_seat: int) -> String:
	if online_seat > 0:
		return "P%d  WASD Move · E Use · Esc Menu" % online_seat
	if co_op:
		return "P1  WASD + E     P2  Arrows + /     Esc Pause"
	if practice:
		return "WASD Move · E Use · Esc Pause"
	return "WASD Move · E Use · Esc Pause · R Restart"


## Mirrors the old two-line hint pair inside one slot: a live notice wins over
## the coach tip so short feedback such as "Order served +115" is not lost.
func _coach_text(state: State, _focused: Dictionary[int, StringName], paused: bool,
		_co_op: bool, online_seat: int) -> String:
	if state.phase != State.Phase.RUNNING or paused:
		return SHIFT_GUIDE
	var seat := online_seat if online_seat > 0 else 1
	var notice := state.notice_for(seat)
	return notice if not notice.is_empty() else _coach.guidance(state, seat)


func _stars(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)
