extends RefCounted

## Context hints for the cook. Reads the level's own ingredient and recipe
## resources, so a hint never names an ingredient the current level does not
## stock. Practice walks the player through the recipe step by step; a scored
## shift only points at the next thing worth doing.

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")


func guidance(state: State, actor_id: int) -> String:
	if state.practice:
		return _practice_tip(state, actor_id)
	return _shift_tip(state, actor_id)


func _practice_tip(state: State, actor_id: int) -> String:
	var held := state.held_item(actor_id)
	if state.served > 0:
		if state.rules.plate_return_time > 0.0:
			return "Practice order served. The plate comes back clean on its own."
		return "Practice order served. Hold Use at the sink with empty hands to wash the plate."
	if state.is_plated(held) and state.matching_order(held) >= 0:
		return _step(state, "Deliver the dish at the serving hatch.")
	var order := state.orders[0] if not state.orders.is_empty() else null
	if order == null:
		return _step(state, "Waiting for the first ticket.")

	if held == State.PLATE:
		var missing := _missing_part(state, order, 0)
		if missing != "":
			return _step(state, "Set the plate on a bench, then bring %s." % missing)
		return _step(state, "Add the last ingredient to the plate.")
	if State.is_single(held):
		var found := state.ingredient(held)
		if found != null and not _ready_for_plate(found, State.single_form(held)):
			return _step(state, _prepare_hint(found))
		return _step(state, "Carry it to a plate.")

	var slot_hint := _slot_hint(state, order)
	if slot_hint != "":
		return _step(state, slot_hint)
	return _step(state, "Take %s from its crate." % _first_component_title(state, order))


func _shift_tip(state: State, actor_id: int) -> String:
	var held := state.held_item(actor_id)
	if state.matching_order(held) >= 0:
		return "Your dish matches a ticket. Take it to the serving hatch."
	if state.clean_plates == 0 and state.dirty_plates > 0 and held == State.EMPTY:
		if state.rules.plate_return_time > 0.0:
			return "No clean plates yet. A served plate comes back by itself."
		return "No clean plates. Hold Use at the sink with empty hands to wash one."
	if not state.orders.is_empty():
		var order := state.orders[0]
		if order.recipe.components.size() > 1:
			return "%s needs %s on one plate." % [order.recipe.title, state.rules.recipe_line(order.recipe)]
	if State.is_single(held):
		var found := state.ingredient(held)
		if found != null and not _ready_for_plate(found, State.single_form(held)):
			return _prepare_hint(found)
	if State.is_plate(held):
		return "Carry the plate to a bench or straight to a ready ingredient."
	return "Check the tickets. Consecutive deliveries earn a streak bonus."


## Names the next ingredient a ticket still needs, or "" when the plate is done.
func _missing_part(state: State, order: State.Ticket, mask: int) -> String:
	for id in order.recipe.components:
		var index := state.rules.ingredient_index(id)
		if index < 0 or mask & (1 << index):
			continue
		var ingredient := state.rules.ingredients[index]
		return "the %s" % ingredient.label(ingredient.plate_form).to_lower()
	return ""


func _ready_for_plate(ingredient: Ingredient, form: int) -> bool:
	return form == ingredient.plate_form


func _prepare_hint(ingredient: Ingredient) -> String:
	if ingredient.can_chop and ingredient.plate_form == Ingredient.CUT:
		return "Put the %s on a chopping board and keep holding Use." % ingredient.title.to_lower()
	if ingredient.can_cook and ingredient.plate_form == Ingredient.COOKED:
		return "Put the %s on a stove and wait for it to cook." % ingredient.title.to_lower()
	return "Bring the %s to a plate." % ingredient.title.to_lower()


## Looks for a station that already holds something the ticket still needs.
func _slot_hint(state: State, order: State.Ticket) -> String:
	for slot in state.slots.values():
		if not State.is_single(slot.item):
			continue
		var ingredient := state.ingredient(slot.item)
		if ingredient == null or not _ready_for_plate(ingredient, State.single_form(slot.item)):
			continue
		if order.recipe.components.has(ingredient.id):
			return "The %s is ready. Bring a plate and use the station to plate it." % ingredient.title.to_lower()
	return ""


func _first_component_title(state: State, order: State.Ticket) -> String:
	for id in order.recipe.components:
		var index := state.rules.ingredient_index(id)
		if index >= 0:
			return state.rules.ingredients[index].title.to_lower()
	return "an ingredient"


## Practice keeps a running step counter so the walkthrough reads as a list.
func _step(state: State, text: String) -> String:
	return "%d  %s" % [mini(state.served * 3 + 1, 9), text]
