extends SceneTree

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")
const Kind := State.Kind
const LEVEL := preload("res://levels/level_01/level_01.tres")
const LEVEL_TWO := preload("res://levels/level_02/level_02.tres")

var failures := 0


func _initialize() -> void:
	_test_configuration()
	_test_combination_and_matching()
	_test_parallel_holds_and_plate_inventory()
	_test_practice_on_a_sinkless_level()
	_test_expiry_and_bell()
	_test_level_two_sushi()
	print("kitchen rule checks: %d failures" % failures)
	quit(1 if failures else 0)


func _test_configuration() -> void:
	var rules: Rules = LEVEL.duplicate()
	_check(rules.validation_error().is_empty(), "level one can be loaded")
	_check(LEVEL_TWO.validation_error().is_empty(), "level two can be loaded")
	rules.order_schedule = [Vector2i(10, 0), Vector2i(5, 1)]
	rules.minimum_deliveries = 1
	_check(not rules.validation_error().is_empty(), "out-of-order tickets are rejected")
	rules.order_schedule = [Vector2i(0, 10)]
	_check(not rules.validation_error().is_empty(), "unknown recipe index is rejected")
	rules.order_schedule = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
	_check(not rules.validation_error().is_empty(), "overlapping tickets fit the HUD")


## Level one only chops, so a plate carries one cut ingredient at a time.
func _test_combination_and_matching() -> void:
	var game := _kitchen()
	game.start([1, 2])
	# The clock waits for the first delivery, so no ticket beyond the first arrives yet.
	game.advance(20.0, {})
	_check(game.orders.size() == 1 and game.shift_time == 0.0, "clock holds until the first dish")

	_chop(game, 1, &"fish", &"prep", &"bench")
	_check(game.slots[&"bench"].item == _single(game, &"fish", Ingredient.CUT), "bench holds the chopped fish")
	game.interact(2, &"plates")
	game.interact(2, &"bench")
	_check(game.held_item(2) == State.plated(1) and game.slots[&"bench"].item == State.EMPTY,
		"plate picks the fish off the bench")
	game.interact(1, &"hatch")
	_check(game.served == 0, "empty-handed chef cannot deliver")
	game.interact(2, &"hatch")
	_check(game.served == 1 and game.dirty_plates == 1, "serving scores the first ticket")
	_check(game.score == LEVEL.recipes[0].points, "first delivery pays the recipe points")
	_check(not game.clock_held(), "clock starts once a dish goes out")

	_chop(game, 1, &"shrimp", &"prep", &"bench")
	game.interact(2, &"plates")
	game.interact(2, &"bench")
	_check(game.held_item(2) == State.plated(2) and game.slots[&"bench"].item == State.EMPTY,
		"a fresh plate takes the chopped shrimp")
	game.interact(2, &"hatch")
	_check(game.served == 1, "a plate with no matching ticket is refused")
	_check(_plate_total(game) == LEVEL.plate_stock, "handoff conserves plates")


func _test_parallel_holds_and_plate_inventory() -> void:
	var game := _kitchen()
	game.start([1, 2])
	game.interact(1, &"fish")
	game.interact(1, &"prep")
	game.advance(0.6, {1: &"prep", 2: &"prep"})
	_check(game.slots[&"prep"].item == _single(game, &"fish", Ingredient.RAW),
		"two workers cannot double-count prep time")
	game.advance(LEVEL.chop_time, {2: &"prep"})
	_check(game.slots[&"prep"].item == _single(game, &"fish", Ingredient.CUT),
		"prep can be continued by the second chef")
	game.interact(1, &"prep")
	game.interact(2, &"prep")
	_check(game.held_item(1) == _single(game, &"fish", Ingredient.CUT) and game.held_item(2) == State.EMPTY,
		"same-frame pickup cannot duplicate an ingredient")
	game.interact(1, &"bin")
	_check(game.food_discarded == 1 and game.held_item(1) == State.EMPTY, "the bin clears food")
	game.interact(1, &"plates")
	game.interact(2, &"plates")
	_check(game.clean_plates == LEVEL.plate_stock - 2 and _plate_total(game) == LEVEL.plate_stock,
		"plate stock is finite")
	game.interact(1, &"bin")
	_check(game.held_item(1) == State.PLATE, "the bin cannot destroy a clean plate")
	game.interact(1, &"plates")
	game.interact(2, &"plates")
	_check(game.clean_plates == LEVEL.plate_stock, "clean plates can be returned")


## Level one has no sink, so a served plate comes back on its own.
func _test_practice_on_a_sinkless_level() -> void:
	var game := _kitchen()
	game.start([1], true)
	game.advance(300.0, {})
	_check(game.orders.size() == 1 and game.phase == State.Phase.RUNNING, "practice ticket never expires")
	game.interact(1, &"plates")
	game.interact(1, &"hatch")
	_check(game.held_item(1) == State.PLATE and game.served == 0, "an empty plate is not a dish")
	# Hands must be free before fetching the next ingredient.
	game.interact(1, &"plates")
	_check(game.held_item(1) == State.EMPTY, "the unused plate goes back on the stack")

	_chop(game, 1, &"fish", &"prep", &"bench")
	game.interact(1, &"plates")
	game.interact(1, &"bench")
	game.interact(1, &"hatch")
	_check(game.served == 1 and game.phase == State.Phase.FINISHED and game.score == 0,
		"practice ends on delivery when the level has no sink")
	_check(game.dirty_plates == 1 and game.clean_plates == LEVEL.plate_stock - 1,
		"the served plate is waiting to come back")
	# A finished shift stops advancing, so check the return on a fresh shift.
	var next := _kitchen()
	next.start([1], true)
	next.dirty_plates = 1
	next.clean_plates = LEVEL.plate_stock - 1
	next.advance(LEVEL.plate_return_time, {})
	_check(next.clean_plates == LEVEL.plate_stock and next.dirty_plates == 0,
		"a served plate returns clean after the return delay")
	_check(next.plates_washed == 1, "automatic returns count as washed plates")


func _test_expiry_and_bell() -> void:
	var game := _kitchen()
	game.start([1])
	_chop(game, 1, &"fish", &"prep", &"bench")
	game.interact(1, &"plates")
	game.interact(1, &"bench")
	game.interact(1, &"hatch")
	_check(game.served == 1 and game.score == LEVEL.recipes[0].points, "first dish starts the clock")
	var before := game.score
	# Serving the first ticket clears it, so nothing expires until the next
	# scheduled ticket runs out its lifetime.
	game.advance(LEVEL.ticket_lifetime, {})
	_check(game.missed == 0 and game.score == before, "no ticket expires before its lifetime ends")
	game.advance(LEVEL.ticket_lifetime / 2.0, {})
	_check(game.missed == 1 and game.score == before - LEVEL.expiry_penalty and game.streak == 0,
		"expiry deducts points and breaks the streak")
	_check(game.late_deductions == LEVEL.expiry_penalty, "only points actually deducted are reported")
	game.advance(LEVEL.duration, {})
	_check(game.phase == State.Phase.FINISHED and game.unserved > 0 and game.stars() == 0,
		"the bell separates expired tickets from still-open ones")
	var final_score := game.score
	game.advance(100.0, {})
	game.interact(1, &"plates")
	_check(game.score == final_score and game.held_item(1) == State.EMPTY, "finished shifts reject inputs")


## Level two boils rice and folds three ingredients onto one plate.
func _test_level_two_sushi() -> void:
	var game := _kitchen_two()
	game.start([1], true)

	game.interact(1, &"rice")
	game.interact(1, &"stove")
	_check(game.slots[&"stove"].item == _single(game, &"rice", Ingredient.RAW), "raw rice goes on the stove")
	game.interact(1, &"rice")
	game.interact(1, &"prep")
	_check(game.slots[&"prep"].item == State.EMPTY and game.held_item(1) != State.EMPTY,
		"a board refuses rice")
	game.interact(1, &"bin")
	_check(game.held_item(1) == State.EMPTY, "the bin clears the refused rice")

	_chop(game, 1, &"fish", &"prep", &"bench")
	game.advance(LEVEL_TWO.cook_time - LEVEL_TWO.chop_time, {})
	_check(game.slots[&"stove"].item == _single(game, &"rice", Ingredient.COOKED), "rice boils into cooked rice")

	game.interact(1, &"plates")
	game.interact(1, &"bench")
	_check(game.held_item(1) == State.plated(1), "plate takes the chopped fish")
	game.interact(1, &"stove")
	_check(game.held_item(1) == State.plated(3) and game.slots[&"stove"].item == State.EMPTY,
		"cooked rice joins the plate straight off the stove")
	# Hands must be free to fetch the nori, so park the plate on the bench first.
	game.interact(1, &"bench")
	_check(game.held_item(1) == State.EMPTY and game.slots[&"bench"].item == State.plated(3),
		"the half-built plate waits on the bench")
	game.interact(1, &"nori")
	game.interact(1, &"bench")
	_check(game.held_item(1) == State.EMPTY and game.slots[&"bench"].item == State.plated(7),
		"raw nori goes onto the plate on the bench")
	game.interact(1, &"bench")
	_check(game.matching_order(game.held_item(1)) == 0, "fish sushi matches the practice ticket")
	game.interact(1, &"hatch")
	_check(game.served == 1 and game.phase == State.Phase.FINISHED, "fish sushi is served")

	_check(LEVEL_TWO.recipe_line(LEVEL_TWO.recipes[0]) == "Chopped fish · Cooked rice · Raw nori",
		"the ticket lists each ingredient in its plated form")


## Takes an ingredient, chops it and leaves it on a bench.
func _chop(game: State, actor: int, crate: StringName, board: StringName, bench: StringName) -> void:
	game.interact(actor, crate)
	game.interact(actor, board)
	game.advance(game.rules.chop_time, {actor: board})
	game.interact(actor, board)
	game.interact(actor, bench)


func _single(game: State, id: StringName, form: int) -> int:
	return State.single(game.rules.ingredient_index(id), form)


func _plate_total(game: State) -> int:
	var total := game.clean_plates + game.dirty_plates
	for item in game.hands.values():
		if State.is_plate(item):
			total += 1
	for slot in game.slots.values():
		if State.is_plate(slot.item):
			total += 1
	return total


func _kitchen() -> State:
	var game := State.new(LEVEL)
	game.register_station(&"fish", Kind.CRATE, &"fish")
	game.register_station(&"shrimp", Kind.CRATE, &"shrimp")
	game.register_station(&"prep", Kind.PREP)
	game.register_station(&"plates", Kind.PLATES)
	game.register_station(&"bench", Kind.COUNTER)
	game.register_station(&"hatch", Kind.HATCH)
	game.register_station(&"bin", Kind.TRASH)
	return game


func _kitchen_two() -> State:
	var game := State.new(LEVEL_TWO)
	game.register_station(&"fish", Kind.CRATE, &"fish")
	game.register_station(&"rice", Kind.CRATE, &"rice")
	game.register_station(&"nori", Kind.CRATE, &"nori")
	game.register_station(&"prep", Kind.PREP)
	game.register_station(&"stove", Kind.STOVE)
	game.register_station(&"plates", Kind.PLATES)
	game.register_station(&"bench", Kind.COUNTER)
	game.register_station(&"hatch", Kind.HATCH)
	game.register_station(&"bin", Kind.TRASH)
	return game


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
