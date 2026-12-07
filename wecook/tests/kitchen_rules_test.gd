extends SceneTree

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Item := State.Item
const Kind := State.Kind
const LEVEL := preload("res://levels/level_01/level_01.tres")

var failures := 0


func _initialize() -> void:
	_test_configuration()
	_test_combination_and_matching()
	_test_parallel_holds_and_plate_inventory()
	_test_practice_can_recover_after_a_discard()
	_test_expiry_and_bell()
	print("kitchen rule checks: %d failures" % failures)
	quit(1 if failures else 0)


func _test_configuration() -> void:
	var rules: Rules = LEVEL.duplicate()
	_check(rules.validation_error().is_empty(), "level can be loaded")
	rules.order_schedule = [Vector2i(10, 0), Vector2i(5, 1)]
	rules.minimum_deliveries = 1
	_check(not rules.validation_error().is_empty(), "out-of-order tickets are rejected")
	rules.order_schedule = [Vector2i(0, 10)]
	_check(not rules.validation_error().is_empty(), "unknown recipe index is rejected")
	rules.order_schedule = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
	_check(not rules.validation_error().is_empty(), "overlapping tickets fit the HUD")


func _test_combination_and_matching() -> void:
	var game := _kitchen()
	game.start([1, 2])
	game.advance(58.0, {})
	game.interact(1, &"rack")
	game.slots[&"stove"].item = Item.ROAST_MUSHROOM
	game.interact(1, &"stove")
	_check(game.held_item(1) == Item.PLATED_MUSHROOM, "first ingredient can be mushroom")
	game.slots[&"stove"].item = Item.ROAST_MUSHROOM
	game.interact(1, &"stove")
	_check(game.held_item(1) == Item.PLATED_MUSHROOM and game.slots[&"stove"].item == Item.ROAST_MUSHROOM,
		"duplicate roast leaves the dish and burner intact")
	game.slots[&"aux"].item = Item.ROAST_PEPPER
	game.interact(1, &"aux")
	_check(game.held_item(1) == Item.PLATED_DUO and game.slots[&"aux"].item == Item.EMPTY,
		"second ingredient combines and empties its burner")
	_check(game.orders[game.matching_order(Item.PLATED_DUO)].recipe == LEVEL.recipes[2],
		"duo matches its own ticket")
	game.interact(1, &"bench")
	game.interact(2, &"bench")
	game.interact(1, &"hatch")
	_check(game.dirty_plates == 0 and game.served == 0, "empty-handed chef cannot deliver")
	game.interact(2, &"hatch")
	_check(game.score == 140 and game.dirty_plates == 1 and game.served == 1,
		"counter handoff and order scoring")
	_check(game.stars() == 0 and game.served_by_recipe[LEVEL.recipes[2]] == 1,
		"recipe stats and minimum deliveries")
	_check(_plate_total(game) == LEVEL.plate_stock, "handoff conserves plates")


func _test_parallel_holds_and_plate_inventory() -> void:
	var game := _kitchen()
	game.start([1, 2])
	game.slots[&"prep"].item = Item.PEPPER
	game.advance(0.7, {1: &"prep", 2: &"prep"})
	_check(game.slots[&"prep"].item == Item.PEPPER, "two workers cannot double-count prep time")
	game.advance(0.5, {2: &"prep"})
	_check(game.slots[&"prep"].item == Item.CUT_PEPPER, "prep can be continued by second chef")
	game.interact(1, &"prep")
	game.interact(2, &"prep")
	_check(game.held_item(1) == Item.CUT_PEPPER and game.held_item(2) == Item.EMPTY,
		"same-frame pickup cannot duplicate an ingredient")
	game.interact(1, &"stove")
	game.advance(LEVEL.cook_time + LEVEL.burn_grace, {})
	_check(game.food_burned == 1 and game.slots[&"stove"].item == Item.BURNT, "burn is counted once")
	game.interact(1, &"stove")
	game.interact(1, &"trash")
	_check(game.food_discarded == 1 and game.held_item(1) == Item.EMPTY, "burnt food can be cleared")
	game.interact(1, &"rack")
	game.interact(2, &"rack")
	_check(game.clean_plates == 0 and _plate_total(game) == LEVEL.plate_stock, "rack stock is finite")
	game.interact(1, &"trash")
	_check(game.held_item(1) == Item.PLATE, "trash cannot destroy a clean plate")
	game.interact(1, &"rack")
	game.interact(2, &"rack")
	_check(game.clean_plates == LEVEL.plate_stock, "clean plates can be returned")


func _test_practice_can_recover_after_a_discard() -> void:
	var game := _kitchen()
	game.start([1], true)
	game.advance(300.0, {})
	_check(game.orders.size() == 1 and game.phase == State.Phase.RUNNING, "practice ticket never expires")
	game.interact(1, &"rack")
	game.slots[&"stove"].item = Item.ROAST_MUSHROOM
	game.interact(1, &"stove")
	game.interact(1, &"hatch")
	_check(game.held_item(1) == Item.PLATED_MUSHROOM and game.served == 0, "wrong dish stays in hand")
	game.interact(1, &"trash")
	game.advance(LEVEL.wash_time, {1: &"sink"})
	_check(game.clean_plates == LEVEL.plate_stock, "discarded dish returns to sink and can be washed")
	game.interact(1, &"rack")
	game.slots[&"stove"].item = Item.ROAST_PEPPER
	game.interact(1, &"stove")
	game.interact(1, &"hatch")
	game.advance(0.1, {})
	_check(game.phase == State.Phase.RUNNING, "earlier washing cannot skip the final practice objective")
	game.advance(LEVEL.wash_time, {1: &"sink"})
	_check(game.phase == State.Phase.FINISHED and game.score == 0, "practice result remains unscored")
	_check(_plate_total(game) == LEVEL.plate_stock, "practice conserves plates")


func _test_expiry_and_bell() -> void:
	var game := _kitchen()
	game.start([1])
	game.interact(1, &"rack")
	game.slots[&"stove"].item = Item.ROAST_PEPPER
	game.interact(1, &"stove")
	game.interact(1, &"hatch")
	game.advance(19 + LEVEL.ticket_lifetime, {})
	_check(game.missed == 1 and game.score == 85 and game.streak == 0,
		"expiry deducts points and breaks streak")
	_check(game.late_deductions == 15, "only points actually deducted are reported")
	game.advance(LEVEL.duration, {})
	_check(game.missed == 5 and game.unserved == 1 and game.stars() == 0,
		"bell separates expired tickets from still-open ones")
	var final_score := game.score
	game.advance(100.0, {1: &"sink"})
	game.interact(1, &"rack")
	_check(game.score == final_score and game.held_item(1) == Item.EMPTY, "finished shifts reject inputs")


func _plate_total(game: State) -> int:
	var total := game.clean_plates + game.dirty_plates
	for item in game.hands.values():
		if item in State.PLATE_ITEMS:
			total += 1
	for slot in game.slots.values():
		if slot.item in State.PLATE_ITEMS:
			total += 1
	return total


func _kitchen() -> State:
	var game := State.new(LEVEL)
	game.register_station(&"prep", Kind.PREP, Item.EMPTY)
	game.register_station(&"stove", Kind.STOVE, Item.EMPTY)
	game.register_station(&"aux", Kind.STOVE, Item.EMPTY)
	game.register_station(&"rack", Kind.PLATES, Item.EMPTY)
	game.register_station(&"sink", Kind.SINK, Item.EMPTY)
	game.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
	game.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
	game.register_station(&"trash", Kind.TRASH, Item.EMPTY)
	return game


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
