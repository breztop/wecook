extends RefCounted

const OrderCard := preload("res://ui/order_card.gd")
const Ingredients := preload("res://ui/ingredient_icons.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Record := preload("res://game/kitchen_record.gd")
const Coach := preload("res://ui/kitchen_coach.gd")
const HUD := preload("res://ui/kitchen_hud.gd")

const SHIFT_GUIDE := "Take ingredients   →   Chop   →   Roast   →   Plate   →   Serve   →   Wash"

var _coach := Coach.new()


func hud_view(state: State, focused: Dictionary[int, StringName], paused: bool, co_op: bool, local_player := 0) -> HUD.View:
	var view := HUD.View.new()
	view.missed = state.missed
	view.served = state.served
	view.elapsed = state.elapsed
	view.streak = state.streak
	view.finished = state.phase == State.Phase.FINISHED
	var remaining := maxi(0, ceili(state.rules.duration - state.elapsed))
	view.clock = "∞" if state.practice else "%02d:%02d" % [floori(remaining / 60.0), remaining % 60]
	view.clock_urgent = not state.practice and remaining <= 15
	view.score = "" if state.practice else str(state.score)
	view.stars = "" if state.practice else _stars(state.stars())
	view.empty_orders = "Service complete" if state.phase == State.Phase.FINISHED else "Waiting for orders"

	var held_one := state.held_item(1)
	var held_two := state.held_item(2)
	var match_one := state.matching_order(held_one)
	var match_two := state.matching_order(held_two) if co_op else -1
	for index in state.orders.size():
		var order := state.orders[index]
		var ticket := HUD.TicketView.new()
		ticket.key = roundi(order.expires_at * 1000) if not state.practice else -1
		ticket.timed = not state.practice
		ticket.title = tr(order.recipe.title)
		ticket.components = order.recipe.components
		ticket.ingredients = tr(order.recipe.ingredients).replace(" on one plate", "")
		if ticket.timed:
			var time_left := order.expires_at - state.elapsed
			ticket.remaining = tr("%ds") % ceili(time_left)
			ticket.urgent = time_left <= 8
			ticket.fraction = time_left / state.rules.ticket_lifetime
		ticket.can_serve = match_one == index or match_two == index
		view.tickets.append(ticket)

	if not state.practice:
		var plates := maxi(0, state.rules.minimum_deliveries - state.served)
		var points := maxi(0, state.rules.star_scores.x - state.score)
		view.goals = tr("Goal reached") if plates + points == 0 else (
			tr("Dishes left: %d") % plates + "\n" + tr("Points left: %d") % points)
	var actor := maxi(1, local_player)
	view.coach = SHIFT_GUIDE if paused and state.rules.recipes[0].components < State.Recipe.FISH else _coach.guidance(state, actor)
	for id in range(1, 3 if co_op else 2):
		var held := state.held_item(id)
		var slot: State.Slot = state.slots.get(focused.get(id, &""))
		var preview := held == State.Item.EMPTY and slot != null and slot.kind == State.Kind.CRATE
		var icon := Ingredients.for_item(slot.stock if preview else held)
		if held in State.PLATE_MASK:
			icon = OrderCard.ICONS.get(State.PLATE_MASK[held])
		var shown := slot.item if not held and slot != null else held
		var ingredients := Ingredients.components_for(shown)
		view.ingredients.append(ingredients)
		view.icons.append(icon if ingredients.is_empty() else null)
		var display_item := shown if not ingredients.is_empty() else held
		var label := tr("Pizza tray" if State.on_tray(display_item) else State.ITEM_NAMES[display_item]).to_upper()
		if held == State.Item.DIRTY_PLATES:
			label += " ×%d" % state.dirty_hands[id]
		view.held.append(label)
		view.preview_icons.append(preview)
		var hint := _actor_hint(state, focused, id)
		if hint == "Check the toppings" and State.on_tray(held):
			var missing := PackedStringArray()
			for bit in [1, 2, 4]:
				if not (State.TRAYS[held] & bit):
					missing.append(tr(State.ITEM_NAMES[State.INPUTS.find_key(bit)]))
			if not missing.is_empty():
				hint = tr("Missing: %s") % ", ".join(missing)
		if state.elapsed < 7 and focused.get(id, &"") == &"" and state.notice_for(id).is_empty():
			if co_op and local_player == 0:
				hint = "WASD   E Use   Shift Dash   Q Throw" if id == 1 else "Arrows   / Use   RShift Dash   . Throw"
			elif local_player == 0 or local_player == id:
				hint = "WASD   E Use   Shift Dash   Q Throw"
		view.hints.append(hint)
	return view


func briefing(rules: State.Rules) -> String:
	return tr("Serve %d dishes   •   Earn %d pts   •   %d seconds") % [
		rules.minimum_deliveries, rules.star_scores.x, int(rules.duration)]


func best_scores(records: Record) -> String:
	return tr("BEST     Solo  %d %s     Local  %d %s     LAN  %d %s") % [
		records.score(false), _stars(records.stars(false)), records.score(true), _stars(records.stars(true)),
		records.score(true, true), _stars(records.stars(true, true)),
	]


func shift_title(state: State) -> String:
	return "Shift cleared" if state.stars() > 0 else "Target missed"


func shift_summary(state: State, best_score: int) -> String:
	var recipes: Array[String] = []
	for recipe in state.rules.recipes:
		recipes.append("%s ×%d" % [tr(recipe.title), state.served_by_recipe.get(recipe, 0)])
	return (tr("%s    %d points     Best: %d\n") % [_stars(state.stars()), state.score, best_score]
		+ tr("%d served  /  %d expired  /  %d open at bell\n") % [state.served, state.missed, state.unserved]
		+ "   •   ".join(recipes) + "\n"
		+ tr("%d washed  /  %d burnt  /  %d discarded  /  −%d late penalty\n") % [
			state.plates_washed, state.food_burned, state.food_discarded, state.late_deductions,
		] + tr("Best streak: %d     Star targets:  %d / %d / %d") % [
			state.best_streak, state.rules.star_scores.x, state.rules.star_scores.y, state.rules.star_scores.z,
		])


func _actor_hint(state: State, focused: Dictionary[int, StringName], actor_id: int) -> String:
	var notice := state.notice_for(actor_id)
	if not notice.is_empty():
		if notice.begins_with("Order served  +"):
			return tr("Order served  +%d") % notice.get_slice("+", 1).to_int()
		return notice
	var contextual := state.action_hint(actor_id, focused.get(actor_id, &""))
	return (contextual if not contextual.is_empty() else "Move toward a work station")


func _stars(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)
