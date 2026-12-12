extends RefCounted

## Kitchen rules for one shift.
##
## Items are plain integers so they survive the network snapshot unchanged:
##   EMPTY / PLATE            bare codes
##   SINGLE_BASE + i * 4 + f  one ingredient `i` in form `f`
##   PLATED_BASE + mask       a plate carrying the ingredients in `mask`
## Masks use one bit per ingredient listed in the level resource.

const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")

enum Phase { READY, RUNNING, FINISHED }
enum Kind { CRATE, PREP, STOVE, HATCH, COUNTER, TRASH, PLATES, SINK }

const EMPTY := 0
const PLATE := 1
const SINGLE_BASE := 16
const FORMS := 4
const PLATED_BASE := 4096
const MAX_ITEM := PLATED_BASE + (1 << Rules.MAX_INGREDIENTS)


static func single(index: int, form: int) -> int:
	return SINGLE_BASE + index * FORMS + form


static func is_single(item: int) -> bool:
	return item >= SINGLE_BASE and item < PLATED_BASE


static func single_index(item: int) -> int:
	@warning_ignore("integer_division")
	return (item - SINGLE_BASE) / FORMS


static func single_form(item: int) -> int:
	return (item - SINGLE_BASE) % FORMS


static func plated(mask: int) -> int:
	return PLATED_BASE + mask


static func is_plated(item: int) -> bool:
	return item >= PLATED_BASE


static func plate_mask(item: int) -> int:
	return item - PLATED_BASE


## A clean plate or any plate that already carries food.
static func is_plate(item: int) -> bool:
	return item == PLATE or item >= PLATED_BASE


class Slot:
	var kind: Kind
	var stock: int
	var item := EMPTY
	var timer := 0.0
	var working := false

	func _init(new_kind: Kind, new_stock: int) -> void:
		kind = new_kind
		stock = new_stock


class Ticket:
	var recipe: Recipe
	var expires_at: float

	func _init(new_recipe: Recipe, deadline: float) -> void:
		recipe = new_recipe
		expires_at = deadline


var rules: Rules
var practice := false
var plates_washed := 0
var food_burned := 0
var food_discarded := 0
var late_deductions := 0
var served_by_recipe: Dictionary[Recipe, int] = {}
var phase := Phase.READY
## Real time since the shift started. Drives notices only.
var elapsed := 0.0
## The level clock. Frozen until the first delivery when the level asks for it.
var shift_time := 0.0
var score := 0
var served := 0
var missed := 0
var unserved := 0
var streak := 0
var best_streak := 0
var clean_plates := 0
var dirty_plates := 0
var orders: Array[Ticket] = []
var slots: Dictionary[StringName, Slot] = {}
var hands: Dictionary[int, int] = {}
var notices: Dictionary[int, String] = {}
var _notice_deadlines: Dictionary[int, float] = {}
var _recipe_masks: Array[int] = []
var _next_order := 0
var _practice_wash_target := 0
var _has_sink := false
## Counts down to the next automatic plate return on sink-less levels.
var _return_timer := 0.0


func _init(level_rules: Rules) -> void:
	rules = level_rules
	for recipe in rules.recipes:
		_recipe_masks.append(rules.recipe_mask(recipe))
	clean_plates = rules.plate_stock


func register_station(id: StringName, kind: Kind, ingredient_id: StringName = &"") -> bool:
	if id.is_empty() or slots.has(id):
		return false
	var stock := EMPTY
	if kind == Kind.CRATE:
		var index := rules.ingredient_index(ingredient_id)
		if index < 0:
			return false
		stock = single(index, Ingredient.RAW)
	elif kind == Kind.SINK:
		_has_sink = true
	slots[id] = Slot.new(kind, stock)
	return true


func reset(actor_ids: Array[int]) -> void:
	phase = Phase.READY
	practice = false
	plates_washed = 0
	food_burned = 0
	food_discarded = 0
	late_deductions = 0
	served_by_recipe.clear()
	elapsed = 0.0
	shift_time = 0.0
	score = 0
	served = 0
	missed = 0
	unserved = 0
	streak = 0
	best_streak = 0
	clean_plates = rules.plate_stock
	dirty_plates = 0
	orders.clear()
	notices.clear()
	_notice_deadlines.clear()
	hands.clear()
	for actor_id in actor_ids:
		hands[actor_id] = EMPTY
	for slot in slots.values():
		slot.item = EMPTY
		slot.timer = 0.0
		slot.working = false
	for id in rules.plate_slots:
		var counter: Slot = slots.get(id)
		if counter != null and counter.kind == Kind.COUNTER and clean_plates > 0:
			counter.item = PLATE
			clean_plates -= 1
	_next_order = 0
	_practice_wash_target = 0
	_return_timer = 0.0


func start(actor_ids: Array[int], practice_mode: bool = false) -> void:
	reset(actor_ids)
	phase = Phase.RUNNING
	practice = practice_mode
	if practice:
		orders.append(Ticket.new(rules.recipes[0], INF))
	else:
		_update_orders()


func held_item(actor_id: int) -> int:
	return hands.get(actor_id, EMPTY)


func remove_actor(actor_id: int) -> void:
	var item := held_item(actor_id)
	if item == PLATE:
		clean_plates += 1
	elif is_plated(item):
		dirty_plates += 1
		food_discarded += 1
	elif item != EMPTY:
		food_discarded += 1
	hands.erase(actor_id)
	notices.erase(actor_id)
	_notice_deadlines.erase(actor_id)


func notice_for(actor_id: int) -> String:
	return notices.get(actor_id, "") if elapsed < _notice_deadlines.get(actor_id, 0.0) else ""


func set_replica_notice(actor_id: int, message: String) -> void:
	_announce(actor_id, message)


func stars() -> int:
	if practice or served < rules.minimum_deliveries:
		return 0
	var earned := 0
	for index in 3:
		if score >= rules.star_scores[index]:
			earned += 1
	return earned


## The shift clock waits for the first delivery on levels that ask for it.
func clock_held() -> bool:
	return not practice and rules.start_on_first_serve and served == 0


func time_left() -> float:
	return maxf(0.0, rules.duration - shift_time)


# The scene controller supplies only holds validated against its current player positions.
# Multiple players on one board or sink advance that station once per tick.
func advance(delta: float, held_work: Dictionary[int, StringName]) -> void:
	if phase != Phase.RUNNING or delta <= 0.0:
		return
	elapsed += delta
	if not practice and not clock_held():
		shift_time = minf(shift_time + delta, rules.duration)
	for slot in slots.values():
		slot.working = false
	for actor_id in held_work:
		var slot: Slot = slots.get(held_work[actor_id])
		if slot != null and hands.has(actor_id) and held_item(actor_id) == EMPTY:
			slot.working = true
	for slot in slots.values():
		_advance_station(slot, delta)
	_return_plates(delta)
	if practice:
		if _practice_wash_target > 0 and plates_washed >= _practice_wash_target:
			phase = Phase.FINISHED
		return
	_update_orders()
	if shift_time >= rules.duration:
		_finish_shift()


# The scene controller validates 3D reach before calling this command.
func interact(actor_id: int, station_id: StringName) -> void:
	if phase != Phase.RUNNING or not hands.has(actor_id) or not slots.has(station_id):
		return
	var slot := slots[station_id]
	var held := held_item(actor_id)
	match slot.kind:
		Kind.CRATE:
			if held == EMPTY:
				hands[actor_id] = slot.stock
			else:
				_announce(actor_id, "Your hands are full")
		Kind.PREP:
			_use_prep(actor_id, slot, held)
		Kind.STOVE:
			_use_stove(actor_id, slot, held)
		Kind.HATCH:
			_serve(actor_id, held)
		Kind.COUNTER:
			_use_counter(actor_id, slot, held)
		Kind.TRASH:
			_use_trash(actor_id, held)
		Kind.PLATES:
			_use_plate_rack(actor_id, held)


func action_hint(actor_id: int, station_id: StringName) -> String:
	var slot: Slot = slots.get(station_id)
	if slot == null:
		return ""
	var held := held_item(actor_id)
	match slot.kind:
		Kind.CRATE:
			return "Take " + item_name(slot.stock).to_lower() if held == EMPTY else "Hands full"
		Kind.PREP:
			if slot.item == EMPTY:
				if held == EMPTY:
					return "Bring an ingredient to chop"
				return "Place the ingredient, then keep holding to chop" if _can_chop(held) \
					else "The board cannot chop that"
			if single_form(slot.item) == Ingredient.RAW:
				return "Hold to chop" if held == EMPTY else "Free your hands to chop"
			return "Pick up " + item_name(slot.item).to_lower() if held == EMPTY else "Free your hands to take it"
		Kind.STOVE:
			if slot.item == EMPTY:
				if held == EMPTY:
					return "Bring something to cook"
				return "Start cooking" if _can_cook(held) else "The stove cannot cook that"
			var form := single_form(slot.item)
			if form == Ingredient.COOKED:
				if _combine(held, slot.item) >= 0:
					return "Plate the food"
				return "Bring a plate" if held != EMPTY else "Bring a plate to take the food"
			if form == Ingredient.BURNT:
				return "Clear the burnt food" if held == EMPTY else "Free your hands to clear it"
			return "Cooking. Bring a plate."
		Kind.HATCH:
			return "Serve " + item_name(held).to_lower() if matching_order(held) >= 0 \
				else "Bring a plated dish with an active order"
		Kind.COUNTER:
			if held != EMPTY and slot.item != EMPTY:
				if _combine(slot.item, held) >= 0 or _combine(held, slot.item) >= 0:
					return "Add to the plate"
				return "Counter occupied"
			return _transfer_hint(held, slot.item, "Set down item")
		Kind.TRASH:
			if held == EMPTY or held == PLATE:
				return "Waste bin"
			return "Discard food"
		Kind.PLATES:
			if held == PLATE:
				return "Return clean plate"
			if held != EMPTY:
				return "Free your hands to take a plate"
			return "Take a clean plate" if clean_plates > 0 else _no_plate_hint()
		Kind.SINK:
			if dirty_plates == 0:
				return "No dishes to wash"
			return "Hold to wash a plate" if held == EMPTY else "Free your hands to wash"
	return ""


## Index of the first open ticket this plate satisfies, or -1.
func matching_order(item: int) -> int:
	if not is_plated(item):
		return -1
	var mask := plate_mask(item)
	for index in orders.size():
		var recipe_index := _recipe_index(orders[index].recipe)
		if recipe_index >= 0 and _recipe_masks[recipe_index] == mask:
			return index
	return -1


func ingredient(item: int) -> Ingredient:
	if not is_single(item):
		return null
	var index := single_index(item)
	return rules.ingredients[index] if index < rules.ingredients.size() else null


func item_name(item: int) -> String:
	if item == EMPTY:
		return "Empty hands"
	if item == PLATE:
		return "Clean plate"
	if is_single(item):
		var found := ingredient(item)
		return found.label(single_form(item)) if found != null else "Unknown food"
	if is_plated(item):
		var index := _recipe_for_mask(plate_mask(item))
		return rules.recipes[index].title if index >= 0 else "Plate in progress"
	return "Unknown item"


## Short HUD wording for a seat chip.
func short_name(item: int) -> String:
	if item == EMPTY:
		return "Empty"
	if item == PLATE:
		return "Plate"
	if is_plated(item):
		var index := _recipe_for_mask(plate_mask(item))
		return rules.recipes[index].title if index >= 0 else "Plating"
	var found := ingredient(item)
	return found.title if found != null else "Food"


## Model for a bare item or a finished dish. Plates in progress return null and
## are drawn from `plated_parts()` instead.
func item_model(item: int) -> PackedScene:
	if item == PLATE:
		return null
	if is_single(item):
		var found := ingredient(item)
		return found.model_for(single_form(item)) if found != null else null
	if is_plated(item):
		var index := _recipe_for_mask(plate_mask(item))
		if index >= 0:
			return rules.recipes[index].dish_model
	return null


## Ingredient models sitting on a plate that is not a finished dish yet.
func plated_parts(item: int) -> Array[PackedScene]:
	var parts: Array[PackedScene] = []
	if not is_plated(item) or _recipe_for_mask(plate_mask(item)) >= 0:
		return parts
	for index in rules.ingredients.size():
		if plate_mask(item) & (1 << index):
			var ingredient := rules.ingredients[index]
			var model := ingredient.model_for(ingredient.plate_form)
			if model != null:
				parts.append(model)
	return parts


func _recipe_index(recipe: Recipe) -> int:
	return rules.recipes.find(recipe)


func _recipe_for_mask(mask: int) -> int:
	return _recipe_masks.find(mask)


func _can_chop(item: int) -> bool:
	var found := ingredient(item)
	return found != null and found.can_chop and single_form(item) == Ingredient.RAW


func _can_cook(item: int) -> bool:
	var found := ingredient(item)
	return found != null and found.can_cook and single_form(item) == found.cook_form


## Adds one ingredient to a plate. Returns the new plate code, or -1 when the
## pair cannot be combined.
func _combine(plate: int, food: int) -> int:
	if not is_plate(plate) or not is_single(food):
		return -1
	var found := ingredient(food)
	if found == null or single_form(food) != found.plate_form:
		return -1
	var bit := 1 << single_index(food)
	# A bare clean plate carries nothing, so its mask is zero rather than the
	# negative value `plate_mask` would give for a code below PLATED_BASE.
	var mask := plate_mask(plate) if is_plated(plate) else 0
	if mask & bit:
		return -1
	return plated(mask | bit)


func _use_prep(actor_id: int, slot: Slot, held: int) -> void:
	if slot.item == EMPTY:
		if _can_chop(held):
			slot.item = held
			slot.timer = 0.0
			hands[actor_id] = EMPTY
		elif held != EMPTY:
			_announce(actor_id, "The board cannot chop that")
		return
	if held != EMPTY:
		_announce(actor_id, "Free your hands first")
		return
	if single_form(slot.item) == Ingredient.CUT:
		hands[actor_id] = slot.item
		slot.item = EMPTY
		slot.timer = 0.0
	else:
		_announce(actor_id, "Keep holding to chop")


func _use_stove(actor_id: int, slot: Slot, held: int) -> void:
	if slot.item == EMPTY:
		if _can_cook(held):
			slot.item = held
			slot.timer = 0.0
			hands[actor_id] = EMPTY
		elif held != EMPTY:
			_announce(actor_id, "The stove cannot cook that")
		return
	var form := single_form(slot.item)
	if form == Ingredient.COOKED:
		var combined := _combine(held, slot.item)
		if combined >= 0:
			hands[actor_id] = combined
			slot.item = EMPTY
			slot.timer = 0.0
		elif held == EMPTY:
			_announce(actor_id, "Bring a plate to take the food")
		else:
			_announce(actor_id, "That plate cannot take this food")
	elif form == Ingredient.BURNT:
		if held == EMPTY:
			hands[actor_id] = slot.item
			slot.item = EMPTY
			slot.timer = 0.0
		else:
			_announce(actor_id, "Free your hands to clear the burnt food")
	else:
		_announce(actor_id, "Still cooking")


func _use_counter(actor_id: int, slot: Slot, held: int) -> void:
	if held == EMPTY or slot.item == EMPTY:
		hands[actor_id] = slot.item
		slot.item = held
		return
	var onto_counter := _combine(slot.item, held)
	if onto_counter >= 0:
		slot.item = onto_counter
		hands[actor_id] = EMPTY
		return
	var onto_hand := _combine(held, slot.item)
	if onto_hand >= 0:
		hands[actor_id] = onto_hand
		slot.item = EMPTY
		return
	_announce(actor_id, "Counter occupied")


func _use_trash(actor_id: int, held: int) -> void:
	if is_single(held):
		food_discarded += 1
		hands[actor_id] = EMPTY
		_announce(actor_id, "Food discarded")
	elif is_plated(held):
		food_discarded += 1
		hands[actor_id] = EMPTY
		dirty_plates += 1
		_announce(actor_id, "Dish discarded. Plate sent to the sink.")


func _use_plate_rack(actor_id: int, held: int) -> void:
	if held == EMPTY and clean_plates > 0:
		clean_plates -= 1
		hands[actor_id] = PLATE
	elif held == PLATE:
		clean_plates += 1
		hands[actor_id] = EMPTY


func _advance_station(slot: Slot, step: float) -> void:
	match slot.kind:
		Kind.PREP:
			if slot.working and _can_chop(slot.item):
				slot.timer += step
				if slot.timer >= rules.chop_time:
					slot.item = single(single_index(slot.item), Ingredient.CUT)
		Kind.STOVE:
			if not is_single(slot.item):
				return
			var form := single_form(slot.item)
			var found := ingredient(slot.item)
			if found == null or not found.can_cook or (form != found.cook_form and form != Ingredient.COOKED):
				return
			slot.timer += step
			if slot.timer >= rules.cook_time + rules.burn_grace:
				slot.item = single(single_index(slot.item), Ingredient.BURNT)
				food_burned += 1
			elif slot.timer >= rules.cook_time and form != Ingredient.COOKED:
				slot.item = single(single_index(slot.item), Ingredient.COOKED)
		Kind.SINK:
			if slot.working and dirty_plates > 0:
				slot.timer += step
				if slot.timer >= rules.wash_time:
					slot.timer = 0.0
					dirty_plates -= 1
					clean_plates += 1
					plates_washed += 1


func _no_plate_hint() -> String:
	return "Wash a plate at the sink" if _has_sink else "Wait for a plate to come back"


func _transfer_hint(held: int, surface: int, verb: String) -> String:
	if held == EMPTY:
		return "Pick up " + item_name(surface).to_lower() if surface != EMPTY else "Nothing to collect"
	if surface != EMPTY:
		return "Set down your held item first"
	return verb


## Sink-less levels bring a served plate back clean after a fixed delay, the way
## the plate return beside the hatch works in the official first levels.
func _return_plates(delta: float) -> void:
	if rules.plate_return_time <= 0.0 or dirty_plates == 0:
		_return_timer = 0.0
		return
	_return_timer += delta
	if _return_timer >= rules.plate_return_time:
		_return_timer = 0.0
		dirty_plates -= 1
		clean_plates += 1
		plates_washed += 1


func _update_orders() -> void:
	while _next_order < rules.order_schedule.size():
		var entry := rules.order_schedule[_next_order]
		if entry.x > shift_time:
			break
		orders.append(Ticket.new(rules.recipes[entry.y], entry.x + rules.ticket_lifetime))
		_next_order += 1
	while not orders.is_empty() and orders[0].expires_at <= shift_time:
		orders.pop_front()
		missed += 1
		streak = 0
		var deduction := mini(score, rules.expiry_penalty)
		score -= deduction
		late_deductions += deduction


func _serve(actor_id: int, item: int) -> void:
	var index := matching_order(item)
	if index < 0:
		_announce(actor_id, "No active order for that item")
		return
	var recipe := orders[index].recipe
	orders.remove_at(index)
	served_by_recipe[recipe] = served_by_recipe.get(recipe, 0) + 1
	hands[actor_id] = EMPTY
	dirty_plates += 1
	served += 1
	streak += 1
	best_streak = maxi(streak, best_streak)
	if practice:
		if _has_sink:
			_practice_wash_target = plates_washed + 1
			_announce(actor_id, "Practice order served. Now wash the plate.")
		else:
			phase = Phase.FINISHED
			_announce(actor_id, "Practice order served")
		return
	var award := recipe.points + mini(streak - 1, 4) * 15
	score += award
	_announce(actor_id, "Order served  +%d" % award)
	if served == rules.order_schedule.size():
		_finish_shift()


func _finish_shift() -> void:
	unserved = orders.size()
	orders.clear()
	phase = Phase.FINISHED


func _announce(actor_id: int, message: String) -> void:
	notices[actor_id] = message
	_notice_deadlines[actor_id] = elapsed + 2.4
