extends SceneTree

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Item := State.Item
const Kind := State.Kind
const LEVEL := preload("res://levels/shared/roast.tres")

var failures := 0


func _initialize() -> void:
	_test_pizza()
	_test_schedules()
	_test_versus()
	_test_cookware()
	_test_pan_transfer()
	_test_board_and_drain()
	_test_plate_hints()
	_test_stacks()
	_test_burnt_pasta()
	_test_sushi()
	_test_configuration()
	_test_combination_and_matching()
	_test_parallel_holds_and_plate_inventory()
	_test_practice_can_recover_after_a_discard()
	_test_expiry_and_bell()
	print("kitchen rule checks: %d failures" % failures)
	quit(1 if failures else 0)


func _test_versus() -> void:
	const Duel := preload("res://modes/versus/versus_match.gd")
	const SOURCE := preload("res://levels/level_01/level_01.tres")
	var rules := Duel.rules_for(SOURCE)
	_check(not SOURCE.fixed_schedule and SOURCE.order_schedule.size() == 14 and SOURCE.duration == 135, "unchanged campaign")
	var fast := State.new(rules)
	var slow := State.new(rules)
	for state: State in [fast, slow]:
		state.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
		state.start([1])
	var total := 0
	for i in Duel.TICKETS:
		if i:
			fast.advance(8, {})
			slow.advance(8, {})
		var ticket := fast.orders[0]
		_check(ticket.recipe == SOURCE.recipes[SOURCE.order_schedule[i % 14].y], "shared sashimi sequence")
		_check(ticket.recipe == slow.orders.back().recipe and slow.orders.back().expires_at == 32 + 8 * i, "shared deadline")
		_check(slow.orders.size() == mini(i + 1, 4), "bounded order rail")
		fast.hands[1] = Item.FISH_PLATE if ticket.recipe == rules.recipes[0] else Item.SHRIMP_PLATE
		fast.interact(1, &"hatch")
		total += 100 + mini(4, i) * 15
		_check(fast.score == total and fast.orders.is_empty(), "no early refill, same combo")
		_check(fast.phase == State.Phase.RUNNING, "last ticket cannot close early")
	fast.advance(12, {})
	slow.advance(12, {})
	_check(fast.phase == State.Phase.FINISHED and slow.phase == fast.phase, "shared bell")
	_check(slow.score == 0 and slow.missed == Duel.TICKETS - 3 and slow.unserved == 3, "no penalty on open tickets")
	var result := Duel.new()
	result.settle(fast, slow, 0)
	_check(result.winner() == 1, "higher net score")
	result = Duel.new()
	result.settle(fast, slow, 1)
	_check(result.winner() == 2, "forfeit takes precedence")


func _test_configuration() -> void:
	var rules: Rules = LEVEL.duplicate()
	_check(rules.validation_error().is_empty(), "level can be loaded")
	rules.order_schedule = [Vector2i(10, 0), Vector2i(5, 1)]
	rules.minimum_deliveries = 1
	_check(not rules.validation_error().is_empty(), "out-of-order tickets are rejected")
	rules.order_schedule = [Vector2i(0, 10)]
	_check(not rules.validation_error().is_empty(), "unknown recipe index is rejected")
	rules.order_schedule = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
	rules.star_scores = Vector3i(1, 2, 3)
	_check(rules.validation_error().is_empty(), "extra orders queue behind the HUD")
	var state := State.new(rules)
	state.start([1])
	state.advance(5, {})
	_check(state.orders.size() == 4 and state.missed == 0, "four visible tickets")
	state.advance(rules.ticket_lifetime - 5, {})
	_check(state.orders.size() == 4 and state.missed == 1 and state.orders[3].expires_at == 2 * rules.ticket_lifetime, "queued ticket receives full patience")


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
	game.advance(LEVEL.chop_time - 0.7, {2: &"prep"})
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
	_check(game.held_item(1) == Item.PLATE and game.dirty_plates == 0, "discard retains clean plate")
	_check(_plate_total(game) == LEVEL.plate_stock, "discard neither loses nor duplicates the plate")
	game.slots[&"stove"].item = Item.ROAST_PEPPER
	game.interact(1, &"stove")
	game.interact(1, &"hatch")
	game.advance(0.1, {})
	_check(game.phase == State.Phase.RUNNING, "earlier washing cannot skip the final practice objective")
	game.interact(1, &"returns")
	game.interact(1, &"sink")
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
	_check(game.orders.size() == 1 and game.orders[0].recipe == LEVEL.recipes[1], "next ticket appears immediately")
	_check(game.orders[0].expires_at == LEVEL.ticket_lifetime, "early ticket gets full patience")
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
	game.register_station(&"returns", Kind.RETURNS, Item.EMPTY)
	game.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
	game.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
	game.register_station(&"trash", Kind.TRASH, Item.EMPTY)
	return game


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _test_sushi() -> void:
	var s := State.new(preload("res://levels/level_03/level_03.tres"))
	for id in [&"a", &"b"]:
		s.register_station(id, Kind.RANGE, Item.EMPTY)
	s.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
	s.register_station(&"waste", Kind.TRASH, Item.EMPTY)
	s.register_station(&"plates", Kind.PLATES, Item.EMPTY)
	s.register_station(&"sink", Kind.SINK, Item.EMPTY)
	s.register_station(&"returns", Kind.RETURNS, Item.EMPTY)
	s.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
	s.register_station(&"rice", Kind.CRATE, Item.RICE)
	s.register_station(&"nori", Kind.CRATE, Item.NORI)
	s.start([1,2],true)
	var a := s.slots[&"a"]
	var b := s.slots[&"b"]
	s.interact(1,&"a")
	s.interact(1,&"rice")
	s.interact(1,&"a")
	s.advance(1.0,{})
	s.interact(1,&"a")
	s.interact(1,&"bench")
	s.advance(24.0,{})
	_check(s.slots[&"bench"].timer == 1.0 and a.item == Item.EMPTY, "pot off heat")
	s.interact(2,&"bench")
	s.interact(2,&"a")
	s.advance(s.rules.boil_time-1.0,{})
	_check(a.item == Item.POT_READY, "pot passed between players")
	s.interact(1,&"plates")
	s.interact(1,&"nori")
	_check(not s.can_use(1,&"nori") and s.matching_order(s.held_item(1)) < 0, "reject duplicate and partial roll")
	s.interact(1,&"bench")
	s.interact(2,&"a")
	s.interact(2,&"bench")
	_check(s.held_item(2)==Item.POT and s.slots[&"bench"].item==Item.RICE_NORI,"pour rice onto a plate")
	s.interact(2,&"a")
	s.hands[1]=Item.CUT_CUCUMBER
	s.interact(1,&"bench")
	s.interact(2,&"bench")
	_check(s.held_item(2)==Item.CUCUMBER_ROLL, "complete shared plate")
	s.interact(2,&"hatch")
	_check(s.dirty_plates == 1 and s.phase == State.Phase.RUNNING,"tea house dirty plate")
	s.interact(1, &"returns")
	s.interact(1, &"sink")
	s.advance(s.rules.wash_time,{1:&"sink"})
	_check(s.clean_plates == 3 and s.phase == State.Phase.FINISHED,"practice wash")
	s.start([1,2])
	var food := preload("res://kitchen/rules/food_pass.gd").new()
	var parcel := food.Parcel.new()
	parcel.owner = 1
	parcel.station = &"b"
	s.interact(1,&"rice")
	_check(food.launch(s,parcel) and food.place(s,food.serial) and b.item == Item.POT_RAW,"toss rice into pot")
	s.advance(s.rules.boil_time + s.rules.burn_grace,{})
	_check(b.item==Item.POT_BURNT and s.food_burned==1,"burnt rice")
	s.interact(2,&"b")
	s.interact(2,&"waste")
	s.interact(2,&"b")
	_check(b.item==Item.POT and b.timer==0 and s.food_discarded==1,"recover pot")


func _test_board_and_drain() -> void:
	var s := State.new(preload("res://levels/level_03/level_03.tres"))
	s.register_station(&"board", Kind.PREP, Item.EMPTY)
	s.register_station(&"plates", Kind.PLATES, Item.EMPTY)
	s.register_station(&"drain", Kind.DRAIN, Item.EMPTY)
	s.register_station(&"sink", Kind.SINK, Item.EMPTY)
	s.register_station(&"returns", Kind.RETURNS, Item.EMPTY)
	s.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
	s.start([1, 2])
	s.hands[1] = Item.NORI
	s.interact(1, &"board")
	s.hands[2] = Item.POT_READY
	s.interact(2, &"board")
	_check(s.held_item(2) == Item.POT_READY and s.slots[&"board"].item == Item.NORI, "rice requires a plate")
	s.interact(1, &"plates")
	s.interact(1, &"board")
	s.interact(1, &"board")
	s.interact(2, &"board")
	_check(s.held_item(2) == Item.POT and s.slots[&"board"].item == Item.RICE_NORI, "pour onto plated nori")
	s.hands[1] = Item.CUT_CUCUMBER
	s.interact(1, &"board")
	s.interact(1, &"board")
	_check(s.held_item(1) == Item.CUCUMBER_ROLL, "finish plated roll on board")
	s.interact(1, &"hatch")
	s.interact(1, &"returns")
	s.interact(1, &"sink")
	s.advance(s.rules.wash_time, {1: &"sink"})
	_check(s.rack_count(s.slots[&"plates"]) == 2 and s.drained_plates == 1, "wash only fills adjacent rack")
	s.hands[2] = Item.POT_READY
	s.interact(2, &"drain")
	_check(s.held_item(2) == Item.POT and s.drained_plates == 0, "pot empties onto drained plate")
	s.interact(1, &"drain")
	_check(s.held_item(1) == Item.RICE_PLATE and _plate_total(s) == 3, "rack keeps plated food and conserves dishes")


func _test_stacks() -> void:
	var s := _kitchen()
	s.register_station(&"second", Kind.PLATES, Item.EMPTY)
	s.register_station(&"drain", Kind.DRAIN, Item.EMPTY)
	s.start([1, 2])
	_check(s.slots[&"rack"].stack == 1 and s.slots[&"second"].stack == 1, "two racks share two plates")
	for rack in [&"rack", &"second"]:
		s.interact(1, rack)
		s.hands[1] = Item.PLATED_PEPPER if rack == &"rack" else Item.PLATED_MUSHROOM
		s.interact(1, &"hatch")
	s.advance(LEVEL.wash_time, {1: &"sink"})
	_check(s.awaiting_pickup == 2 and s.in_sink == 0 and s.plates_washed == 0, "dirty stack waits at return")
	s.interact(1, &"returns")
	s.interact(2, &"returns")
	s.interact(1, &"trash")
	_check(s.dirty_hands.get(1) == 2 and s.held_item(2) == Item.EMPTY, "dirty stack cannot duplicate or be trashed")
	s.interact(1, &"bench")
	s.interact(2, &"bench")
	s.interact(2, &"sink")
	_check(s.in_sink == 2 and s.awaiting_pickup == 0 and s.held_item(2) == Item.EMPTY, "carry whole stack to sink")
	s.advance(LEVEL.wash_time, {1: &"sink", 2: &"sink"})
	_check(s.in_sink == 1 and s.drained_plates == 1, "wash one plate at a time")
	s.advance(LEVEL.wash_time, {2: &"sink"})
	_check(s.dirty_plates == 0 and s.drained_plates == 2 and _plate_total(s) == 2, "stack conserved")
	var rules: Rules = LEVEL.duplicate()
	rules.plate_stock = 0
	rules.auto_plates = true
	var unlimited := State.new(rules)
	unlimited.register_station(&"rack", Kind.PLATES, Item.EMPTY)
	unlimited.start([1, 2])
	unlimited.interact(1, &"rack")
	unlimited.interact(2, &"rack")
	_check(unlimited.rack_count(unlimited.slots[&"rack"]) == State.UNLIMITED_DISPLAY, "unlimited display stays full")


func _test_plate_hints() -> void:
	var s := State.new(preload("res://levels/level_03/level_03.tres"))
	s.register_station(&"plates", Kind.PLATES, Item.EMPTY)
	s.register_station(&"drain", Kind.DRAIN, Item.EMPTY)
	s.register_station(&"sink", Kind.SINK, Item.EMPTY)
	s.register_station(&"returns", Kind.RETURNS, Item.EMPTY)
	s.start([1])
	_check(not s.can_use(1, &"drain") and s.action_hint(1, &"drain") == "Take a plate from the rack", "empty drain")
	s.slots[&"plates"].stack = 0
	s.slots[&"sink"].stack = 1
	s.dirty_plates = 1
	_check(s.action_hint(1, &"plates") == "Wash a plate at the sink", "dirty plates need washing")
	s.advance(s.rules.wash_time, {1: &"sink"})
	_check(s.action_hint(1, &"plates") == "Take a plate beside the sink", "empty initial rack")
	_check(s.can_use(1, &"drain") and s.action_hint(1, &"drain") == "Take a clean plate", "stocked drain")
	var auto := State.new(preload("res://levels/level_01/level_01.tres"))
	auto.register_station(&"plates", Kind.PLATES, Item.EMPTY)
	auto.register_station(&"trash", Kind.TRASH, Item.EMPTY)
	auto.start([1, 2, 3])
	auto.interact(1, &"plates")
	auto.interact(2, &"plates")
	_check(auto.action_hint(3, &"plates") == "All plates are in use", "no sink on auto-return levels")
	auto.hands[1] = Item.RICE_NORI
	auto.interact(1, &"trash")
	_check(auto.held_item(1) == Item.PLATE and auto.clean_plates == 0 and auto.food_discarded == 1,
			"discarding a partial roll keeps the plate in hand without restocking")


func _test_burnt_pasta() -> void:
	var s := State.new(preload("res://levels/level_05/level_05.tres"))
	s.register_station(&"stove", Kind.RANGE, Item.EMPTY)
	s.register_station(&"waste", Kind.TRASH, Item.EMPTY)
	for split in [true, false]:
		s.start([1])
		s.hands[1] = Item.PASTA
		s.interact(1, &"stove")
		if split:
			s.advance(s.rules.boil_time, {})
			_check(s.slots[&"stove"].item == Item.PASTA_READY, "pasta ready before burning")
			s.advance(s.rules.burn_grace, {})
		else:
			s.advance(s.rules.boil_time + s.rules.burn_grace, {})
		s.interact(1, &"stove")
		_check(s.held_item(1) == Item.PASTA_BURNT and s.food_burned == 1, "burnt pasta remains pasta")
		_check(State.ITEM_NAMES[s.held_item(1)] == "Burnt pasta", "burnt pasta inventory name")
		s.interact(1, &"waste")
		_check(s.held_item(1) == Item.POT and s.food_discarded == 1, "empty burnt pasta pot")


func _test_pan_transfer() -> void:
	const Pass := preload("res://kitchen/rules/food_pass.gd")
	for ingredient in State.PAN_FOOD:
		var s := State.new(preload("res://levels/level_05/level_05.tres"))
		s.register_station(&"pan", Kind.PAN, Item.EMPTY)
		s.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
		s.register_station(&"bin", Kind.TRASH, Item.EMPTY)
		s.start([1, 2])
		var food := Pass.new()
		var parcel := Pass.Parcel.new()
		parcel.owner = 1
		parcel.station = &"pan"
		s.hands[1] = ingredient
		_check(food.launch(s, parcel) and food.place(s, food.serial), "throw into skillet")
		s.advance(1, {})
		s.interact(1, &"pan")
		_check(s.held_item(1) == State.PAN_FOOD[ingredient], "lift cooking skillet")
		s.interact(1, &"bench")
		s.advance(s.rules.cook_time, {})
		_check(s.slots[&"bench"].timer == 1, "pause skillet on bench")
		s.interact(2, &"bench")
		s.interact(2, &"pan")
		s.advance(s.rules.cook_time - 1, {})
		_check(s.slots[&"pan"].item == State.FRYING[State.PAN_FOOD[ingredient]], "resume skillet")
		s.advance(s.rules.burn_grace, {})
		s.interact(2, &"pan")
		_check(s.held_item(2) == Item.PAN_BURNT and s.slots[&"pan"].item == Item.EMPTY, "lift burnt skillet")
		s.interact(2, &"bin")
		_check(s.held_item(2) == Item.SKILLET and s.food_discarded == 1, "keep empty skillet")


func _test_cookware() -> void:
	var s := State.new(preload("res://levels/level_05/level_05.tres"))
	s.register_station(&"pan", Kind.PAN, Item.EMPTY)
	s.register_station(&"stove", Kind.RANGE, Item.EMPTY)
	s.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
	s.register_station(&"rack", Kind.PLATES, Item.EMPTY)
	s.start([1, 2])
	s.hands[1] = Item.CUT_TOMATO
	s.interact(1, &"pan")
	s.hands[2] = Item.PASTA
	s.interact(2, &"stove")
	s.advance(10.9, {})
	_check(s.slots[&"stove"].item == Item.PASTA_RAW, "pasta takes eleven seconds")
	s.advance(0.1, {})
	s.interact(1, &"pan")
	_check(s.held_item(1) == Item.HOT_TOMATO and s.slots[&"pan"].item == Item.EMPTY, "lift full pan")
	_check(not s.accepts(&"pan", Item.CUT_TOMATO), "bare burner cannot fry")
	s.interact(1, &"bench")
	s.advance(1, {})
	_check(s.slots[&"bench"].timer == 11, "pan stops heating off stove")
	s.interact(2, &"rack")
	s.interact(2, &"bench")
	_check(s.held_item(2) == Item.SAUCE_DISH and s.slots[&"bench"].item == Item.SKILLET, "plate from pan")
	s.interact(1, &"bench")
	s.interact(1, &"pan")
	s.interact(2, &"bench")
	s.interact(1, &"stove")
	s.interact(1, &"bench")
	_check(s.held_item(1) == Item.POT and s.slots[&"bench"].item == Item.TOMATO_PASTA_DISH, "pour onto sauce")
	s.interact(1, &"stove")
	_check(s.slots[&"pan"].item == Item.SKILLET and s.slots[&"stove"].item == Item.POT, "both vessels returned")

	var fryer := State.new(preload("res://levels/level_07/level_07.tres"))
	fryer.register_station(&"fryer", Kind.FRYER, Item.EMPTY)
	fryer.start([1])
	fryer.hands[1] = Item.CUT_POTATO
	fryer.interact(1, &"fryer")
	fryer.advance(fryer.rules.cook_time, {})
	fryer.interact(1, &"fryer")
	_check(fryer.held_item(1) == Item.EMPTY, "fried food cannot be handled loose")
	fryer.hands[1] = Item.PLATE
	fryer.interact(1, &"fryer")
	_check(fryer.held_item(1) == Item.FRIES_DISH, "plate from fryer")


func _test_schedules() -> void:
	var counts := [14, 12, 14, 14, 16, 16, 18, 18, 20, 22]
	for i in counts.size():
		var rules: Rules = preload("res://levels/catalog.gd").rules(i)
		_check(rules.chop_time == 4.6 and rules.boil_time == 11, "station timing")
		_check(rules.order_schedule.size() == counts[i], "doubled order count")
		var s := State.new(rules)
		s.register_station(&"hatch", Kind.HATCH, Item.EMPTY)
		s.register_station(&"returns", Kind.RETURNS, Item.EMPTY)
		s.start([1])
		var expected := 0
		for ticket in rules.order_schedule:
			var recipe := rules.recipes[ticket.y]
			_check(s.orders.size() == 1 and s.orders[0].recipe == recipe, "next recipe")
			expected += recipe.points + mini(4, s.served) * 15
			s.hands[1] = State.PLATE_MASK.find_key(recipe.components)
			s.interact(1, &"hatch")
		_check(s.phase == State.Phase.FINISHED and s.served == counts[i] and s.score == expected, "full schedule and streak")


func _test_pizza() -> void:
	var s := State.new(preload("res://levels/level_13/level_13.tres"))
	s.register_station(&"tray", Kind.PIZZA_TRAY, Item.EMPTY)
	s.register_station(&"oven", Kind.OVEN, Item.EMPTY)
	s.register_station(&"bench", Kind.COUNTER, Item.EMPTY)
	s.start([1, 2])
	s.hands[1] = Item.CUT_DOUGH
	s.interact(1, &"bench")
	s.hands[2] = Item.CUT_CHEESE
	_check(not s.can_use(2, &"bench"), "bare counter cannot assemble pizza")
	s.interact(1, &"bench")
	s.interact(1, &"tray")
	s.interact(2, &"tray")
	s.hands[2] = Item.CUT_CHEESE
	_check(not s.can_use(2, &"tray"), "reject duplicate cheese")
	s.interact(1, &"tray")
	_check(not s.can_use(1, &"oven"), "incomplete pizza stays out of oven")
	s.interact(1, &"bench")
	s.hands[2] = Item.CUT_TOMATO
	_check(s.can_use(2, &"bench"), "add on bench")
	s.interact(1, &"bench")
	s.interact(1, &"tray")
	s.interact(2, &"tray")
	s.hands[1] = Item.CUT_CHICKEN
	s.interact(1, &"tray")
	s.hands[1] = Item.CUT_SAUSAGE
	_check(not s.can_use(1, &"tray"), "no mixed meats")
	s.interact(2, &"tray")
	s.interact(2, &"oven")
	s.hands[1] = Item.PLATE
	_check(not s.can_use(1, &"oven"), "no raw pizza on plate")
	s.advance(s.rules.bake_time, {})
	s.interact(1, &"oven")
	_check(s.held_item(1) == Item.CHICKEN_PIZZA_DISH and s.slots[&"oven"].item == Item.TRAY_0, "plate baked chicken pizza")
	s.interact(2, &"oven")
	s.hands[2] = Item.BASE_15
	s.interact(2, &"oven")
	s.advance(s.rules.bake_time+s.rules.burn_grace+0.1, {})
	_check(s.slots[&"oven"].item == Item.BURNT_TRAY and s.food_burned == 1, "pizza burns")
	s.interact(2, &"oven")
	_check(s.held_item(2) == Item.TRAY_0 and not s.slots[&"oven"].item, "recover burnt tray")
	s.register_station(&"trash", Kind.TRASH, Item.EMPTY)
	s.register_station(&"prep", Kind.PREP, Item.EMPTY)
	s.slots[&"prep"].item = Item.CUT_CHEESE
	s.interact(2, &"prep")
	_check(s.held_item(2) == Item.TRAY_4 and not s.slots[&"prep"].item, "collect cheese before dough")
	s.interact(2, &"trash")
	_check(s.held_item(2) == Item.TRAY_0 and not s.can_use(2, &"trash"), "only discard toppings")
	s.hands[2] = Item.TRAY_20
	s.lose_food(2)
	_check(s.held_item(2) == Item.TRAY_0, "keep tray after fall")
	for target in [7,15,23]:
		_check_tray_order(s, Item.TRAY_0, target, target)
	var icons := preload("res://ui/ingredient_icons.gd")
	_check(icons.components_for(Item.TRAY_20).size() == 2, "chicken and cheese without dough")
	_check(icons.components_for(Item.TRAY_0).is_empty(), "no phantom dough")
	_check(icons.components_for(Item.CHICKEN_PIZZA_DISH).size() == 4, "plated pizza icons")
	_check(icons.components_for(Item.CHEESEBURGER_DISH).size() == 3, "burger icons")


func _check_tray_order(s: State, tray: State.Item, remaining: int, target: int) -> void:
	if not remaining:
		_check(State.TRAYS.get(tray) == target and tray in State.COOKED, "complete pizza in any order")
		return
	for bit in [1,2,4,8,16]:
		if bit & remaining:
			_check_tray_order(s, s.assemble(tray, State.INPUTS.find_key(bit)), remaining ^ bit, target)
