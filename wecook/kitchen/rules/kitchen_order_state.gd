extends "res://kitchen/rules/kitchen_food_catalog.gd"

## Order queue, scoring state, and schedule advancement. Kept on the same
## KitchenState instance for existing level overrides and packet fields.

class Ticket:
	var recipe: Recipe
	var expires_at: float

	func _init(new_recipe: Recipe, deadline: float) -> void:
		recipe = new_recipe
		expires_at = deadline

var rules: Rules
var practice := false
var served_by_recipe: Dictionary[Recipe, int] = {}
var phase := Phase.READY
var elapsed := 0.0
var score := 0
var served := 0
var last_dish := Item.EMPTY
var missed := 0
var unserved := 0
var streak := 0
var best_streak := 0
var late_deductions := 0
var orders: Array[Ticket] = []
var _next_order := 0


func stars() -> int:
	if practice or served < rules.minimum_deliveries:
		return 0
	var earned := 0
	for index in 3:
		if score >= rules.star_scores[index]:
			earned += 1
	return earned


func matching_order(item: Item) -> int:
	var components := PLATE_MASK.get(item,-1) as int
	if components <= 0:
		return -1
	for index in orders.size():
		if orders[index].recipe.components == components:
			return index
	return -1


func round_index() -> int:
	var index := 0
	for boundary in rules.round_ends:
		if served >= boundary:
			index += 1
	return mini(index, rules.round_ends.size() - 1)


# Only visible orders lose patience. Process events in time order even when
# a long frame spans several expirations and releases.
func _update_orders(previous := 0.0) -> void:
	if not rules.round_ends.is_empty():
		for ticket in orders.duplicate():
			if ticket.expires_at <= elapsed:
				missed += 1
				streak = 0
				var penalty := mini(score, rules.expiry_penalty)
				score -= penalty
				late_deductions += penalty
				ticket.expires_at = elapsed + rules.ticket_lifetime
		while _next_order < rules.round_ends[round_index()] and orders.size() < Rules.DISPLAY_ORDER_LIMIT:
			orders.append(Ticket.new(rules.recipes[rules.order_schedule[_next_order].y], elapsed + rules.ticket_lifetime))
			_next_order += 1
		return
	while true:
		var deadline := orders[0].expires_at if not orders.is_empty() else INF
		var issue := INF
		if _next_order < rules.order_schedule.size() and orders.size() < Rules.DISPLAY_ORDER_LIMIT:
			issue = maxf(previous, rules.order_schedule[_next_order].x)
		if minf(issue, deadline) > elapsed:
			break
		if deadline <= issue:
			previous = deadline
			orders.pop_front()
			missed += 1
			streak = 0
			var deduction := mini(score, rules.expiry_penalty)
			score -= deduction
			late_deductions += deduction
		else:
			var entry := rules.order_schedule[_next_order]
			orders.append(Ticket.new(rules.recipes[entry.y], issue + rules.ticket_lifetime))
			_next_order += 1
	if not rules.fixed_schedule:
		_refill_orders()


# Pull the next ticket forward when the rail empties. Replace missed tickets
# after the schedule ends so the delivery goal stays reachable until closing.
func _refill_orders() -> void:
	if orders.is_empty() and elapsed < rules.duration:
		var entry := rules.order_schedule[_next_order % rules.order_schedule.size()]
		orders.append(Ticket.new(rules.recipes[entry.y], elapsed + rules.ticket_lifetime))
		_next_order += 1


func _finish_shift() -> void:
	unserved = orders.size()
	orders.clear()
	phase = Phase.FINISHED
