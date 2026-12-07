extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Record := preload("res://game/kitchen_record.gd")
const Coach := preload("res://ui/kitchen_coach.gd")
const HUD := preload("res://ui/kitchen_hud.gd")

const SHIFT_GUIDE := "Take ingredients   →   Chop   →   Roast   →   Plate   →   Serve   →   Wash"

var _coach := Coach.new()


func hud_view(state: State, focused: Dictionary[int, StringName], paused: bool, co_op: bool) -> HUD.View:
	var view := HUD.View.new()
	var remaining := maxi(0, ceili(state.rules.duration - state.elapsed))
	view.clock = "Untimed" if state.practice else "%02d:%02d" % [floori(remaining / 60.0), remaining % 60]
	view.clock_urgent = not state.practice and remaining < 15
	view.score = "Practice" if state.practice else "%d   %s" % [state.score, _stars(state.stars())]
	view.controls = "P1  WASD + E     P2  Arrows + / or KP 0\nEsc  Pause     R  Restart" if co_op else (
		"WASD or Arrows  Move     E or Space  Use\nEsc  Pause     R  Restart")
	view.empty_orders = "Service complete" if state.phase == State.Phase.FINISHED else "Waiting for orders"

	var held_one := state.held_item(1)
	var held_two := state.held_item(2)
	var match_one := state.matching_order(held_one)
	var match_two := state.matching_order(held_two) if co_op else -1
	for index in state.orders.size():
		var order := state.orders[index]
		var ticket := HUD.TicketView.new()
		ticket.timed = not state.practice
		var timer := ""
		if ticket.timed:
			var time_left := order.expires_at - state.elapsed
			timer = "  •  %ds" % ceili(time_left)
			ticket.urgent = time_left <= 8
			ticket.fraction = time_left / state.rules.ticket_lifetime
		ticket.text = order.recipe.title + timer + "\n" + order.recipe.ingredients
		ticket.can_serve = match_one == index or match_two == index
		view.tickets.append(ticket)

	view.inventory = "%d clean  •  %d to wash\nP1: %s" % [
		state.clean_plates, state.dirty_plates, State.ITEM_NAMES[held_one],
	]
	if co_op:
		view.inventory += "\nP2: " + State.ITEM_NAMES[held_two]
	view.service_log = "%d served  /  %d expired\n%d order streak" % [state.served, state.missed, state.streak]
	view.goals = "Deliver a dish and wash its plate" if state.practice else (
		"Clear: %d/%d served  •  %d pts" % [
			mini(state.served, state.rules.minimum_deliveries), state.rules.minimum_deliveries, state.rules.star_scores.x,
		])
	view.coach = SHIFT_GUIDE
	if state.phase == State.Phase.RUNNING and not paused:
		view.coach = _coach.guidance(state, 1)
		view.player_one_hint = _actor_hint(state, focused, 1, co_op)
		if co_op:
			view.player_two_hint = _actor_hint(state, focused, 2, co_op)
	return view


func briefing(rules: State.Rules) -> String:
	return ("Serve at least %d dishes and earn %d points.\n" % [rules.minimum_deliveries, rules.star_scores.x]
		+ "A Dockside duo needs both roasts on the same plate.\n"
		+ "Try the untimed practice to learn the stations.")


func best_scores(records: Record) -> String:
	return "Solo best  %d pts %s     Co-op best  %d pts %s" % [
		records.score(false), _stars(records.stars(false)), records.score(true), _stars(records.stars(true)),
	]


func shift_title(state: State) -> String:
	return "Shift cleared" if state.stars() > 0 else "Target missed"


func shift_summary(state: State, best_score: int) -> String:
	var recipes: Array[String] = []
	for recipe in state.rules.recipes:
		recipes.append("%s ×%d" % [recipe.title, state.served_by_recipe.get(recipe, 0)])
	return ("%s    %d points     Best: %d\n" % [_stars(state.stars()), state.score, best_score]
		+ "%d served  /  %d expired  /  %d open at bell\n" % [state.served, state.missed, state.unserved]
		+ "   •   ".join(recipes) + "\n"
		+ "%d washed  /  %d burnt  /  %d discarded  /  −%d late penalty\n" % [
			state.plates_washed, state.food_burned, state.food_discarded, state.late_deductions,
		] + "Best streak: %d     Star targets:  %d / %d / %d" % [
			state.best_streak, state.rules.star_scores.x, state.rules.star_scores.y, state.rules.star_scores.z,
		])


func _actor_hint(state: State, focused: Dictionary[int, StringName], actor_id: int, co_op: bool) -> String:
	var prefix := "P%d   " % actor_id if co_op else ""
	var notice := state.notice_for(actor_id)
	if not notice.is_empty():
		return prefix + notice
	var contextual := state.action_hint(actor_id, focused.get(actor_id, &""))
	return prefix + (contextual if not contextual.is_empty() else "Move toward a work station")


func _stars(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)
