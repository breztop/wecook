extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")


func guidance(state: State, actor_id: int) -> String:
	if state.held_item(actor_id) == State.Item.DIRTY_PLATES:
		return "Bring dirty plates to the sink"
	if state.awaiting_pickup and not state.in_sink and (state.practice or not state.clean_plates):
		return "Collect dirty plates at the return"
	if state.served > 0 and state.practice:
		return "7/7  Hold Use at the sink with empty hands to wash the plate."
	if state.held_item(actor_id) in State.BURNT:
		return "Discard the burnt food at the waste chute, then try another ingredient."
	if State.RINSE_MAP.has(state.held_item(actor_id)):
		return "Put the seafood in the rinse station, then hold Use with empty hands."
	var mask := state.rules.recipes[0].components
	if mask >= State.Recipe.FISH:
		if state.matching_order(state.held_item(actor_id))>=0:
			return "Your dish matches a ticket. Take it to the courier hatch."
		if not state.clean_plates and state.in_sink:
			return "Plate rack empty? Hold Use at the wash sink with empty hands."
		if state.orders:
			mask = state.orders[0].recipe.components
		if mask == State.Recipe.MANTOU:
			return "Knead flour, proof in a free rack, shape, steam, then plate."
		if mask in [State.Recipe.PORK_BAO, State.Recipe.GREEN_BAO, State.Recipe.BEEF_CARROT_BAO, State.Recipe.SHRIMP_BAO, State.Recipe.SCALLION_ROLL]:
			return "Knead and proof dough, roll a wrapper, prepare filling, form, steam and plate."
		if mask == State.Recipe.STEAMED_CRAB:
			return "Catch and rinse the crab, chop it, steam it, then plate and serve."
		if mask == State.Recipe.STEAMED_LOBSTER:
			return "Catch and rinse the lobster, steam it whole, then plate and serve."
		if mask == State.Recipe.CLAM_SOUP:
			return "Catch and rinse the clams, boil them in the soup kettle, then plate and serve."
		if mask == State.Recipe.GARLIC_SCALLOPS:
			return "Grill the scallops, then plate and serve."
		if mask == State.Recipe.GRILLED_SQUID:
			return "Slice the squid into rings, grill it, then plate and serve."
		if mask == State.Recipe.SHRIMP_SUSHI:
			return "Rinse and slice the shrimp, boil rice, then combine on a plate."
		if mask == 2147483648:
			return "Slice fish and steam it directly."
		if mask >= 16777216:
			return "Mix in the bowl, pour into the cooker, then return the bowl."
		if mask >= 2097152:
			return "Fill a tray in any order. Bake, plate and retrieve the tray."
		if mask & 524288:
			return "Fry chopped beef, plate with a bun and chopped toppings."
		if mask & State.Recipe.WRAP:
			return "Boil rice, fry chopped filling and add a tortilla."
		if mask & State.Recipe.PASTA:
			return "Boil pasta. Chop and fry the toppings, then plate together."
		if mask & State.Recipe.LETTUCE:
			return "Chop each vegetable on the ticket and plate together."
		if mask & (State.Recipe.FRIES | State.Recipe.NUGGETS):
			return "Chop chicken or potato, then toss it into the fryer."
		if mask == State.Recipe.FISH:
			return "Slice fish or shrimp, plate and serve."
		if state.orders and state.orders[0].recipe.components == State.Recipe.SHRIMP:
			return "Slice shrimp, plate and serve."
		return "Boil rice, slice the filling and add nori to the plate."
	if not state.practice:
		return _shift_tip(state, actor_id)

	var held := state.held_item(actor_id)
	if held == State.Item.PLATED_PEPPER:
		return "6/7  Deliver the plated pepper at the courier hatch."
	if held == State.Item.CUT_PEPPER:
		return "3/7  Put the chopped pepper on either stove."
	if held == State.Item.PEPPER:
		return "2/7  Use the board or aim with Q and release to throw. Hold Use to chop."
	for slot in state.slots.values():
		if slot.kind == State.Kind.STOVE and slot.item in [State.Item.CUT_PEPPER, State.Item.ROAST_PEPPER]:
			if held == State.Item.PLATE:
				return "5/7  When the stove says READY, use it again to plate the roast."
			return "4/7  Take a clean plate from the rack while the pepper roasts."
	for slot in state.slots.values():
		if slot.kind == State.Kind.PREP and slot.item == State.Item.CUT_PEPPER:
			return "2/7  Release Use, then press again to pick up the chopped pepper."
		if slot.kind == State.Kind.PREP and slot.item == State.Item.PEPPER:
			return "2/7  Hold Use with empty hands until the pepper is chopped."
		if slot.kind == State.Kind.COUNTER and slot.item == State.Item.PLATED_PEPPER:
			return "6/7  Pick up the pepper plate from the bench and deliver it at the hatch."
	if held == State.Item.PLATE:
		return "1/7  Set your plate on the bench or return it to the rack, then grab a pepper."
	if held != State.Item.EMPTY:
		return "1/7  Set down or discard the other ingredient before taking a red pepper."
	return "1/7  Press Use at the red pepper crate."


func _shift_tip(state: State, actor_id: int) -> String:
	var held := state.held_item(actor_id)
	if state.matching_order(held) >= 0:
		return "Your dish matches a ticket. Take it to the courier hatch."
	if state.clean_plates == 0 and state.in_sink > 0 and held == State.Item.EMPTY:
		return "Plate rack empty? Hold Use at the wash sink with empty hands."
	for order in state.orders:
		if order.recipe.components == (State.Recipe.PEPPER | State.Recipe.MUSHROOM):
			return "Dockside duo: add one roast to the plate, then use that plate on the other roast."
	if held in State.RAW:
		return "Put the ingredient on the prep board and keep holding Use."
	if held in State.CHOPPED:
		return "Put the chopped ingredient on either stove."
	if held == State.Item.PLATE:
		return "Use a stove with a ready roast to plate it."
	return "Check the tickets. Consecutive deliveries earn a streak bonus."
