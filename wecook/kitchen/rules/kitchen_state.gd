extends RefCounted

const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")

enum Phase { READY, RUNNING, FINISHED }
enum Kind { CRATE, PREP, STOVE, HATCH, COUNTER, TRASH, PLATES, SINK }
enum Item {
	EMPTY, PEPPER, MUSHROOM, CUT_PEPPER, CUT_MUSHROOM,
	ROAST_PEPPER, ROAST_MUSHROOM, BURNT, PLATE, PLATED_PEPPER, PLATED_MUSHROOM, PLATED_DUO,
}

const RAW := [Item.PEPPER, Item.MUSHROOM]
const CHOPPED := [Item.CUT_PEPPER, Item.CUT_MUSHROOM]
const DISHES := [Item.ROAST_PEPPER, Item.ROAST_MUSHROOM]
const PLATED := [Item.PLATED_PEPPER, Item.PLATED_MUSHROOM, Item.PLATED_DUO]
const PLATE_ITEMS := [Item.PLATE, Item.PLATED_PEPPER, Item.PLATED_MUSHROOM, Item.PLATED_DUO]
const ROAST_COMPONENTS := {Item.ROAST_PEPPER: Recipe.PEPPER, Item.ROAST_MUSHROOM: Recipe.MUSHROOM}
const ITEM_NAMES := [
	"Empty hands", "Red pepper", "Moon mushroom", "Chopped pepper",
	"Chopped mushroom", "Roasted pepper", "Roasted mushroom", "Burnt food",
	"Clean plate", "Pepper roast", "Mooncap roast", "Dockside duo",
]


class Slot:
	var kind: Kind
	var stock: Item
	var item := Item.EMPTY
	var timer := 0.0
	var working := false

	func _init(new_kind: Kind, new_stock: Item) -> void:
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
var elapsed := 0.0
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
var hands: Dictionary[int, Item] = {}
var notices: Dictionary[int, String] = {}
var _notice_deadlines: Dictionary[int, float] = {}
var _next_order := 0
var _practice_wash_target := 0


func _init(level_rules: Rules) -> void:
	rules = level_rules
	clean_plates = rules.plate_stock


func register_station(id: StringName, kind: Kind, stock: Item) -> bool:
	if id.is_empty() or slots.has(id) or (kind == Kind.CRATE and stock not in RAW):
		return false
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
		hands[actor_id] = Item.EMPTY
	for slot in slots.values():
		slot.item = Item.EMPTY
		slot.timer = 0.0
		slot.working = false
	_next_order = 0
	_practice_wash_target = 0


func start(actor_ids: Array[int], practice_mode: bool = false) -> void:
	reset(actor_ids)
	phase = Phase.RUNNING
	practice = practice_mode
	if practice:
		orders.append(Ticket.new(rules.recipes[0], INF))
	else:
		_update_orders()


func held_item(actor_id: int) -> Item:
	return hands.get(actor_id, Item.EMPTY)


func notice_for(actor_id: int) -> String:
	return notices.get(actor_id, "") if elapsed < _notice_deadlines.get(actor_id, 0.0) else ""


func stars() -> int:
	if practice or served < rules.minimum_deliveries:
		return 0
	var earned := 0
	for index in 3:
		if score >= rules.star_scores[index]:
			earned += 1
	return earned


# The scene controller supplies only holds validated against its current player positions.
# Multiple players on one board or sink advance that station once per tick.
func advance(delta: float, held_work: Dictionary[int, StringName]) -> void:
	if phase != Phase.RUNNING or delta <= 0.0:
		return
	var step := delta if practice else minf(delta, rules.duration - elapsed)
	elapsed += step
	for slot in slots.values():
		slot.working = false
	for actor_id in held_work:
		var slot: Slot = slots.get(held_work[actor_id])
		if slot != null and hands.has(actor_id) and held_item(actor_id) == Item.EMPTY:
			slot.working = true
	for slot in slots.values():
		_advance_station(slot, step)
	if practice:
		if _practice_wash_target > 0 and plates_washed >= _practice_wash_target:
			phase = Phase.FINISHED
		return
	_update_orders()
	if elapsed >= rules.duration:
		_finish_shift()


# The scene controller validates 3D reach before calling this command.
func interact(actor_id: int, station_id: StringName) -> void:
	if phase != Phase.RUNNING or not hands.has(actor_id) or not slots.has(station_id):
		return
	var slot := slots[station_id]
	var held := held_item(actor_id)
	match slot.kind:
		Kind.CRATE:
			if held == Item.EMPTY:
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
			if held != Item.EMPTY and slot.item != Item.EMPTY:
				_announce(actor_id, "Counter occupied")
			else:
				hands[actor_id] = slot.item
				slot.item = held
		Kind.TRASH:
			if held == Item.BURNT or held in RAW or held in CHOPPED:
				food_discarded += 1
				hands[actor_id] = Item.EMPTY
				_announce(actor_id, "Food discarded")
			elif held in PLATED:
				food_discarded += 1
				hands[actor_id] = Item.EMPTY
				dirty_plates += 1
				_announce(actor_id, "Dish discarded. Plate sent to sink.")
		Kind.PLATES:
			_use_plate_rack(actor_id, held)


func accepts(id: StringName, item: Item) -> bool:
	var slot := slots[id]
	return slot.item == Item.EMPTY and (slot.kind == Kind.COUNTER or
			(slot.kind == Kind.PREP and item in RAW) or (slot.kind == Kind.STOVE and item in CHOPPED))


func can_use(actor: int, id: StringName) -> bool:
	var slot := slots[id]
	var held := held_item(actor)
	if held != Item.EMPTY and accepts(id, held):
		return true
	match slot.kind:
		Kind.CRATE:
			return held == Item.EMPTY
		Kind.PREP:
			return held == Item.EMPTY and (slot.item in RAW or slot.item in CHOPPED)
		Kind.COUNTER:
			return held == Item.EMPTY and slot.item != Item.EMPTY
		Kind.STOVE:
			return (slot.item == Item.BURNT and held == Item.EMPTY) or (
					slot.item in DISHES and _can_plate(held, slot.item))
		Kind.HATCH:
			return matching_order(held) >= 0
		Kind.PLATES:
			return held == Item.PLATE or (held == Item.EMPTY and clean_plates > 0)
		Kind.SINK:
			return held == Item.EMPTY and dirty_plates > 0
		Kind.TRASH:
			return held != Item.PLATE and held != Item.EMPTY
	return false


func action_hint(actor_id: int, station_id: StringName) -> String:
	var slot: Slot = slots.get(station_id)
	if slot == null:
		return ""
	var held := held_item(actor_id)
	match slot.kind:
		Kind.CRATE:
			return "Take " + ITEM_NAMES[slot.stock].to_lower() if held == Item.EMPTY else "Hands full"
		Kind.PREP:
			if slot.item in RAW:
				return "Hold to chop" if held == Item.EMPTY else "Free your hands to chop"
			return _transfer_hint(held, slot.item, RAW, "Place ingredient, then keep holding to chop")
		Kind.STOVE:
			if slot.item in CHOPPED:
				return "Roasting. Bring a clean plate."
			if slot.item in DISHES:
				if _can_plate(held, slot.item):
					return "Plate the roast" if held == Item.PLATE else "Add roast to make a Dockside duo"
				return "That ingredient is already plated" if held in PLATED else "Bring a clean plate"
			return _transfer_hint(held, slot.item, CHOPPED, "Start roasting")
		Kind.HATCH:
			return "Serve " + ITEM_NAMES[held].to_lower() if matching_order(held) >= 0 else "Bring a plated dish with an active order"
		Kind.COUNTER:
			return _transfer_hint(held, slot.item, [], "Set down item")
		Kind.TRASH:
			if held == Item.EMPTY or held == Item.PLATE:
				return "Waste chute"
			return "Discard food"
		Kind.PLATES:
			if held == Item.PLATE:
				return "Return clean plate"
			if held != Item.EMPTY:
				return "Free your hands to take a plate"
			return "Take a clean plate" if clean_plates > 0 else "Wash a plate at the sink"
		Kind.SINK:
			if dirty_plates == 0:
				return "No dishes to wash"
			return "Hold to wash a plate" if held == Item.EMPTY else "Free your hands to wash"
	return ""


func matching_order(item: Item) -> int:
	var components := PLATE_ITEMS.find(item)
	if components <= 0:
		return -1
	for index in orders.size():
		if orders[index].recipe.components == components:
			return index
	return -1


func _can_plate(held: Item, roast: Item) -> bool:
	var on_plate := PLATE_ITEMS.find(held)
	var component: int = ROAST_COMPONENTS[roast]
	return on_plate >= 0 and (on_plate & component) == 0


func _use_prep(actor_id: int, slot: Slot, held: Item) -> void:
	if slot.item == Item.EMPTY and held in RAW:
		slot.item = held
		hands[actor_id] = Item.EMPTY
	elif slot.item in CHOPPED and held == Item.EMPTY:
		hands[actor_id] = slot.item
		slot.item = Item.EMPTY
		slot.timer = 0.0


func _use_stove(actor_id: int, slot: Slot, held: Item) -> void:
	if slot.item == Item.EMPTY and held in CHOPPED:
		slot.item = held
		hands[actor_id] = Item.EMPTY
	elif slot.item in DISHES and _can_plate(held, slot.item):
		var combined: int = PLATE_ITEMS.find(held) | ROAST_COMPONENTS[slot.item]
		hands[actor_id] = PLATE_ITEMS[combined]
		slot.item = Item.EMPTY
		slot.timer = 0.0
	elif slot.item == Item.BURNT and held == Item.EMPTY:
		hands[actor_id] = Item.BURNT
		slot.item = Item.EMPTY
		slot.timer = 0.0


func _use_plate_rack(actor_id: int, held: Item) -> void:
	if held == Item.EMPTY and clean_plates > 0:
		clean_plates -= 1
		hands[actor_id] = Item.PLATE
	elif held == Item.PLATE:
		clean_plates += 1
		hands[actor_id] = Item.EMPTY


func _advance_station(slot: Slot, step: float) -> void:
	match slot.kind:
		Kind.PREP:
			if slot.working and slot.item in RAW:
				slot.timer += step
				if slot.timer >= rules.chop_time:
					slot.item = CHOPPED[RAW.find(slot.item)]
		Kind.STOVE:
			if slot.item in CHOPPED or slot.item in DISHES:
				slot.timer += step
				if slot.timer >= rules.cook_time + rules.burn_grace:
					slot.item = Item.BURNT
					food_burned += 1
				elif slot.timer >= rules.cook_time and slot.item in CHOPPED:
					slot.item = DISHES[CHOPPED.find(slot.item)]
		Kind.SINK:
			if slot.working and dirty_plates > 0:
				slot.timer += step
				if slot.timer >= rules.wash_time:
					slot.timer = 0.0
					dirty_plates -= 1
					clean_plates += 1
					plates_washed += 1


func _transfer_hint(held: Item, surface: Item, inputs: Array, verb: String) -> String:
	if held == Item.EMPTY:
		return "Pick up " + ITEM_NAMES[surface].to_lower() if surface != Item.EMPTY else "Nothing to collect"
	if surface != Item.EMPTY:
		return "Set down your held item first"
	return verb if inputs.is_empty() or held in inputs else "Bring the right ingredient"


func _update_orders() -> void:
	while _next_order < rules.order_schedule.size():
		var entry := rules.order_schedule[_next_order]
		if entry.x > elapsed:
			break
		orders.append(Ticket.new(rules.recipes[entry.y], entry.x + rules.ticket_lifetime))
		_next_order += 1
	while not orders.is_empty() and orders[0].expires_at <= elapsed:
		orders.pop_front()
		missed += 1
		streak = 0
		var deduction := mini(score, rules.expiry_penalty)
		score -= deduction
		late_deductions += deduction


func _serve(actor_id: int, item: Item) -> void:
	var index := matching_order(item)
	if index < 0:
		_announce(actor_id, "No active order for that item")
		return
	var recipe := orders[index].recipe
	orders.remove_at(index)
	served_by_recipe[recipe] = served_by_recipe.get(recipe, 0) + 1
	hands[actor_id] = Item.EMPTY
	dirty_plates += 1
	served += 1
	streak += 1
	best_streak = maxi(streak, best_streak)
	if practice:
		_practice_wash_target = plates_washed + 1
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
