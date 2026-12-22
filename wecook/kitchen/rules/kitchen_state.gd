extends RefCounted

const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")

enum Phase { READY, RUNNING, FINISHED }
enum Kind { CRATE, PREP, STOVE, HATCH, COUNTER, TRASH, PLATES, SINK, RANGE, PAN, FRYER, DRAIN, RETURNS }
enum Item {
	EMPTY, PEPPER, MUSHROOM, CUT_PEPPER, CUT_MUSHROOM,
	ROAST_PEPPER, ROAST_MUSHROOM, BURNT, PLATE, PLATED_PEPPER, PLATED_MUSHROOM, PLATED_DUO,
	FISH, SHRIMP, CUCUMBER, CUT_FISH, CUT_SHRIMP, CUT_CUCUMBER, RICE, NORI,
	POT, POT_RAW, POT_READY, POT_BURNT,
	FISH_PLATE, SHRIMP_PLATE, CUCUMBER_PLATE, RICE_PLATE, NORI_PLATE,
	FISH_RICE, FISH_NORI, CUCUMBER_RICE, CUCUMBER_NORI, RICE_NORI, FISH_ROLL, CUCUMBER_ROLL,
	TOMATO, LETTUCE, POTATO, CHICKEN, BEEF, PASTA, WRAP, CUT_TOMATO, CUT_LETTUCE, CUT_POTATO, CUT_CHICKEN, CUT_BEEF, PASTA_RAW, PASTA_READY, HOT_TOMATO, HOT_BEEF, HOT_FISH, HOT_SHRIMP, HOT_MUSHROOM, HOT_CHICKEN, HOT_POTATO, TOMATO_PASTA_DISH, SALAD_DISH, TOMATO_SALAD_DISH, GARDEN_SALAD_DISH, FRIES_DISH, NUGGETS_DISH, COMBO_DISH, BEEF_PASTA_DISH, SEAFOOD_PASTA_DISH, MUSHROOM_PASTA_DISH, BEEF_WRAP_DISH, MUSHROOM_WRAP_DISH, PASTA_DISH, SAUCE_DISH, TOMATO_DISH, LETTUCE_CUCUMBER_DISH, TOMATO_CUCUMBER_DISH, BEEF_DISH, SEARED_FISH_DISH, SEARED_SHRIMP_DISH, PASTA_SEARED_FISH_DISH, PASTA_SEARED_SHRIMP_DISH, SEARED_FISH_SEARED_SHRIMP_DISH, SAUTEED_MUSHROOM_DISH, WRAP_DISH, RICE_WRAP_DISH, RICE_BEEF_DISH, WRAP_BEEF_DISH, RICE_SAUTEED_MUSHROOM_DISH, WRAP_SAUTEED_MUSHROOM_DISH,
	NORI_RICE, PASTA_BURNT, SKILLET,
	PAN_TOMATO, PAN_BEEF, PAN_FISH, PAN_SHRIMP, PAN_MUSHROOM, PAN_BURNT, DIRTY_PLATES,
}

const RAW := [Item.PEPPER, Item.MUSHROOM, Item.FISH, Item.SHRIMP, Item.CUCUMBER, Item.RICE, Item.NORI, Item.TOMATO, Item.LETTUCE, Item.POTATO, Item.CHICKEN, Item.BEEF, Item.PASTA, Item.WRAP]
const CHOPPED := [Item.CUT_PEPPER, Item.CUT_MUSHROOM, Item.CUT_FISH, Item.CUT_SHRIMP, Item.CUT_CUCUMBER, Item.CUT_TOMATO, Item.CUT_LETTUCE, Item.CUT_POTATO, Item.CUT_CHICKEN, Item.CUT_BEEF]
const POTS := [Item.POT, Item.POT_RAW, Item.POT_READY, Item.POT_BURNT, Item.PASTA_RAW, Item.PASTA_READY, Item.PASTA_BURNT]
const BURNT := [Item.BURNT, Item.PAN_BURNT, Item.POT_BURNT, Item.PASTA_BURNT]
const CHOPPABLE := [Item.PEPPER, Item.MUSHROOM, Item.FISH, Item.SHRIMP, Item.CUCUMBER, Item.TOMATO, Item.LETTUCE, Item.POTATO, Item.CHICKEN, Item.BEEF]
const ROASTABLE := [Item.CUT_PEPPER, Item.CUT_MUSHROOM]
const DISHES := [Item.ROAST_PEPPER, Item.ROAST_MUSHROOM]
# Plate masks are recipe IDs, never enum offsets. A partial roll can be
# set down, exchanged between cooks, and completed in any order.
const PLATE_MASK := {
	Item.PLATE:0, Item.PLATED_PEPPER:1, Item.PLATED_MUSHROOM:2, Item.PLATED_DUO:3,
	Item.FISH_PLATE:Recipe.FISH, Item.SHRIMP_PLATE:Recipe.SHRIMP, Item.CUCUMBER_PLATE:Recipe.CUCUMBER,
	Item.RICE_PLATE:Recipe.RICE, Item.NORI_PLATE:Recipe.NORI,
	Item.FISH_RICE:Recipe.FISH|Recipe.RICE, Item.FISH_NORI:Recipe.FISH|Recipe.NORI,
	Item.CUCUMBER_RICE:Recipe.CUCUMBER|Recipe.RICE, Item.CUCUMBER_NORI:Recipe.CUCUMBER|Recipe.NORI,
	Item.RICE_NORI:Recipe.RICE|Recipe.NORI, Item.FISH_ROLL:Recipe.FISH_ROLL, Item.CUCUMBER_ROLL:Recipe.CUCUMBER_ROLL,
	Item.TOMATO_PASTA_DISH: Recipe.PASTA | Recipe.SAUCE,
	Item.SALAD_DISH: Recipe.LETTUCE,
	Item.TOMATO_SALAD_DISH: Recipe.LETTUCE | Recipe.TOMATO,
	Item.GARDEN_SALAD_DISH: Recipe.LETTUCE | Recipe.TOMATO | Recipe.CUCUMBER,
	Item.FRIES_DISH: Recipe.FRIES,
	Item.NUGGETS_DISH: Recipe.NUGGETS,
	Item.COMBO_DISH: Recipe.FRIES | Recipe.NUGGETS,
	Item.BEEF_PASTA_DISH: Recipe.PASTA | Recipe.BEEF,
	Item.SEAFOOD_PASTA_DISH: Recipe.PASTA | Recipe.SEARED_FISH | Recipe.SEARED_SHRIMP,
	Item.MUSHROOM_PASTA_DISH: Recipe.PASTA | Recipe.SAUTEED_MUSHROOM,
	Item.BEEF_WRAP_DISH: Recipe.RICE | Recipe.WRAP | Recipe.BEEF,
	Item.MUSHROOM_WRAP_DISH: Recipe.RICE | Recipe.WRAP | Recipe.SAUTEED_MUSHROOM,
	Item.PASTA_DISH: Recipe.PASTA,
	Item.SAUCE_DISH: Recipe.SAUCE,
	Item.TOMATO_DISH: Recipe.TOMATO,
	Item.LETTUCE_CUCUMBER_DISH: Recipe.LETTUCE | Recipe.CUCUMBER,
	Item.TOMATO_CUCUMBER_DISH: Recipe.TOMATO | Recipe.CUCUMBER,
	Item.BEEF_DISH: Recipe.BEEF,
	Item.SEARED_FISH_DISH: Recipe.SEARED_FISH,
	Item.SEARED_SHRIMP_DISH: Recipe.SEARED_SHRIMP,
	Item.PASTA_SEARED_FISH_DISH: Recipe.PASTA | Recipe.SEARED_FISH,
	Item.PASTA_SEARED_SHRIMP_DISH: Recipe.PASTA | Recipe.SEARED_SHRIMP,
	Item.SEARED_FISH_SEARED_SHRIMP_DISH: Recipe.SEARED_FISH | Recipe.SEARED_SHRIMP,
	Item.SAUTEED_MUSHROOM_DISH: Recipe.SAUTEED_MUSHROOM,
	Item.WRAP_DISH: Recipe.WRAP,
	Item.RICE_WRAP_DISH: Recipe.RICE | Recipe.WRAP,
	Item.RICE_BEEF_DISH: Recipe.RICE | Recipe.BEEF,
	Item.WRAP_BEEF_DISH: Recipe.WRAP | Recipe.BEEF,
	Item.RICE_SAUTEED_MUSHROOM_DISH: Recipe.RICE | Recipe.SAUTEED_MUSHROOM,
	Item.WRAP_SAUTEED_MUSHROOM_DISH: Recipe.WRAP | Recipe.SAUTEED_MUSHROOM,
}
const PLATE_ITEMS := PLATE_MASK
const PLATE_PARTS := {Item.NORI_RICE: Recipe.RICE | Recipe.NORI, Item.CUT_FISH:Recipe.FISH, Item.CUT_SHRIMP:Recipe.SHRIMP, Item.CUT_CUCUMBER:Recipe.CUCUMBER, Item.NORI:Recipe.NORI, Item.POT_READY:Recipe.RICE, Item.CUT_LETTUCE: Recipe.LETTUCE, Item.CUT_TOMATO: Recipe.TOMATO, Item.PASTA_READY: Recipe.PASTA, Item.WRAP: Recipe.WRAP, Item.HOT_TOMATO: Recipe.SAUCE, Item.HOT_BEEF: Recipe.BEEF, Item.HOT_FISH: Recipe.SEARED_FISH, Item.HOT_SHRIMP: Recipe.SEARED_SHRIMP, Item.HOT_MUSHROOM: Recipe.SAUTEED_MUSHROOM, Item.HOT_CHICKEN: Recipe.NUGGETS, Item.HOT_POTATO: Recipe.FRIES}
const FULL_POTS := [Item.POT_READY, Item.PASTA_READY]
const BOILING := {Item.POT_RAW: Item.POT_READY, Item.PASTA_RAW: Item.PASTA_READY}
const PAN_FOOD := {Item.CUT_TOMATO: Item.PAN_TOMATO, Item.CUT_BEEF: Item.PAN_BEEF, Item.CUT_FISH: Item.PAN_FISH, Item.CUT_SHRIMP: Item.PAN_SHRIMP, Item.CUT_MUSHROOM: Item.PAN_MUSHROOM}
const FRYING := {Item.PAN_TOMATO: Item.HOT_TOMATO, Item.PAN_BEEF: Item.HOT_BEEF, Item.PAN_FISH: Item.HOT_FISH, Item.PAN_SHRIMP: Item.HOT_SHRIMP, Item.PAN_MUSHROOM: Item.HOT_MUSHROOM}
const SKILLETS := [Item.SKILLET, Item.PAN_BURNT, Item.PAN_TOMATO, Item.PAN_BEEF, Item.PAN_FISH, Item.PAN_SHRIMP, Item.PAN_MUSHROOM, Item.HOT_TOMATO, Item.HOT_BEEF, Item.HOT_FISH, Item.HOT_SHRIMP, Item.HOT_MUSHROOM]
const FRY_FOOD := {Item.CUT_CHICKEN: Item.HOT_CHICKEN, Item.CUT_POTATO: Item.HOT_POTATO}
const HOT := [Item.HOT_TOMATO, Item.HOT_BEEF, Item.HOT_FISH, Item.HOT_SHRIMP, Item.HOT_MUSHROOM, Item.HOT_CHICKEN, Item.HOT_POTATO]
const ROAST_COMPONENTS := {Item.ROAST_PEPPER: Recipe.PEPPER, Item.ROAST_MUSHROOM: Recipe.MUSHROOM}
const ITEM_NAMES := [
	"Empty hands", "Red pepper", "Moon mushroom", "Chopped pepper",
	"Chopped mushroom", "Roasted pepper", "Roasted mushroom", "Burnt food",
	"Clean plate", "Pepper roast", "Mooncap roast", "Dockside duo",
	"Fish","Shrimp","Cucumber","Sliced fish","Sliced shrimp","Sliced cucumber","Rice","Nori",
	"Empty pot","Rice pot","Cooked rice","Burnt rice",
	"Fish sashimi","Shrimp sashimi","Cucumber plate","Rice plate","Nori plate",
	"Fish and rice","Fish and nori","Cucumber and rice","Cucumber and nori","Rice and nori","Fish sushi","Cucumber sushi",
	"Tomato", "Lettuce", "Potato", "Chicken", "Beef", "Pasta", "Tortilla", "Chopped tomato", "Chopped lettuce", "Chopped potato", "Chopped chicken", "Chopped beef", "Pot of pasta", "Boiled pasta", "Tomato sauce", "Fried beef", "Seared fish", "Seared shrimp", "Fried mushroom", "Fried chicken", "Fried potato", "Tomato pasta", "Green salad", "Tomato salad", "Garden salad", "Fries", "Nuggets", "Chicken & fries", "Beef pasta", "Seafood pasta", "Mushroom pasta", "Beef burrito", "Mushroom burrito", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate", "Partial plate",
	"Rice and nori", "Burnt pasta", "Empty pan",
	"Pan of tomato", "Pan of beef", "Pan of fish", "Pan of shrimp", "Pan of mushroom", "Burnt pan contents", "Dirty plates",
]


class Slot:
	var kind: Kind
	var stock: Item
	var item := Item.EMPTY
	var timer := 0.0
	var working := false
	var stack := 0

	func _init(new_kind: Kind, new_stock: Item) -> void:
		kind = new_kind
		stock = new_stock
		reset()

	func reset() -> void:
		stack = 0
		item = Item.EMPTY
		if kind == Kind.RANGE:
			item = Item.POT
		elif kind == Kind.PAN:
			item = Item.SKILLET
		timer = 0.0
		working = false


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
var last_dish := Item.EMPTY
var missed := 0
var unserved := 0
var streak := 0
var best_streak := 0
const UNLIMITED_DISPLAY := 6
var _racks: Array[Slot] = []
var _drain: Slot
var _returns: Slot
var _sink: Slot
var dirty_hands: Dictionary[int, int] = {}
var drained_plates: int:
	get:
		return _drain.stack if _drain else 0
var clean_plates: int:
	get:
		var count := drained_plates
		for rack in _racks:
			count += rack_count(rack)
		return count
var awaiting_pickup: int:
	get:
		return _returns.stack if _returns else 0
var in_sink: int:
	get:
		return _sink.stack if _sink else 0
var dirty_plates := 0
var orders: Array[Ticket] = []
var slots: Dictionary[StringName, Slot] = {}
var pot_times: Dictionary[int,float] = {}
var hands: Dictionary[int, Item] = {}
var notices: Dictionary[int, String] = {}
var _notice_deadlines: Dictionary[int, float] = {}
var grain := Item.RICE
var _next_order := 0
var _practice_wash_target := 0


func _init(level_rules: Rules) -> void:
	rules = level_rules
	for recipe in rules.recipes:
		if recipe and recipe.components & Recipe.PASTA:
			grain = Item.PASTA


func register_station(id: StringName, kind: Kind, stock: Item) -> bool:
	if id.is_empty() or slots.has(id) or (kind == Kind.CRATE and stock not in RAW):
		return false
	slots[id] = Slot.new(kind, stock)
	match kind:
		Kind.PLATES:
			_racks.append(slots[id])
			_fill_racks()
		Kind.DRAIN:
			_drain = slots[id]
		Kind.RETURNS:
			_returns = slots[id]
		Kind.SINK:
			_sink = slots[id]
	return true


# Split a finite supply between physical racks, including split kitchens.
func _fill_racks() -> void:
	for i in _racks.size():
		_racks[i].stack = floori(float(rules.plate_stock + _racks.size() - i - 1) / _racks.size())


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
	last_dish = Item.EMPTY
	missed = 0
	unserved = 0
	streak = 0
	best_streak = 0
	dirty_plates = 0
	dirty_hands.clear()
	orders.clear()
	notices.clear()
	_notice_deadlines.clear()
	hands.clear()
	pot_times.clear()
	for actor_id in actor_ids:
		hands[actor_id] = Item.EMPTY
	for slot in slots.values():
		slot.reset()
	_fill_racks()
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
	_update_orders(elapsed - step)
	if elapsed >= rules.duration:
		_finish_shift()


# The scene controller validates 3D reach before calling this command.
func interact(actor_id: int, station_id: StringName) -> void:
	if phase != Phase.RUNNING or not hands.has(actor_id) or not slots.has(station_id):
		return
	var slot := slots[station_id]
	var held := held_item(actor_id)
	if held == Item.DIRTY_PLATES or slot.kind == Kind.RETURNS or slot.item == Item.DIRTY_PLATES:
		if can_use(actor_id, station_id):
			_move_dirty_stack(actor_id, slot, held)
		return
	if _combine(actor_id,slot,held):
		return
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
		Kind.PAN, Kind.FRYER, Kind.RANGE, Kind.COUNTER:
			if not can_use(actor_id, station_id):
				return
			if held == Item.EMPTY:
				hands[actor_id] = slot.item
				pot_times[actor_id] = slot.timer
				slot.item = Item.EMPTY
				slot.timer = 0
			else:
				place_item(slot, held, pot_times.get(actor_id, 0.0))
				hands[actor_id] = Item.EMPTY
		Kind.TRASH:
			if (held in SKILLETS or held in POTS) and held not in [Item.SKILLET, Item.POT]:
				hands[actor_id] = Item.POT if held in POTS else Item.SKILLET
				pot_times[actor_id] = 0
				food_discarded += 1
			elif held in [Item.BURNT, Item.NORI_RICE] or held in HOT or held in RAW or held in CHOPPED:
				food_discarded += 1
				hands[actor_id] = Item.EMPTY
				_announce(actor_id, "Food discarded")
			elif held in PLATE_MASK and held != Item.PLATE:
				food_discarded += 1
				hands[actor_id] = Item.PLATE
				_announce(actor_id, "Food discarded")
		Kind.PLATES, Kind.DRAIN:
			_use_plate_rack(actor_id, slot, held)


func _move_dirty_stack(actor: int, slot: Slot, held: Item) -> void:
	if held == Item.EMPTY:
		dirty_hands[actor] = slot.stack
		hands[actor] = Item.DIRTY_PLATES
		slot.stack = 0
		slot.item = Item.EMPTY
	else:
		slot.stack += dirty_hands[actor]
		dirty_hands.erase(actor)
		hands[actor] = Item.EMPTY
		if slot.kind == Kind.COUNTER:
			slot.item = Item.DIRTY_PLATES


func _return_plate() -> void:
	if rules.auto_plates:
		if not _racks.is_empty():
			_change_rack(_racks[0], 1)
	else:
		_returns.stack += 1
		dirty_plates += 1


func _combined(plate:Item, ingredient:Item) -> Item:
	if plate not in PLATE_MASK or ingredient not in PLATE_PARTS:
		return Item.EMPTY
	var current:int = PLATE_MASK[plate]
	var added:int = PLATE_PARTS[ingredient]
	if current & added:
		return Item.EMPTY
	var mask := current | added
	for recipe in rules.recipes:
		if (mask & recipe.components) == mask:
			return PLATE_MASK.find_key(mask)
	return Item.EMPTY


func rack_count(slot: Slot) -> int:
	if slot.kind == Kind.PLATES and rules.plate_stock == 0:
		return UNLIMITED_DISPLAY
	return slot.stack


func _change_rack(slot: Slot, delta: int) -> void:
	if slot.kind != Kind.PLATES or rules.plate_stock > 0:
		slot.stack += delta


func heat_time(slot: Slot) -> float:
	return rules.boil_time if slot.kind == Kind.RANGE else rules.cook_time


func _surface_item(slot: Slot) -> Item:
	if slot.kind == Kind.CRATE:
		return slot.stock
	if slot.kind in [Kind.PLATES, Kind.DRAIN] and slot.item == Item.EMPTY and rack_count(slot) > 0:
		return Item.PLATE
	return slot.item


func merge_plates(a: Item, b: Item) -> Item:
	var left: int = PLATE_MASK.get(a, 0)
	var right: int = PLATE_MASK.get(b, 0)
	if not left or not right or left & right:
		return Item.EMPTY
	var combined := left | right
	for recipe in rules.recipes:
		if combined & recipe.components == combined:
			var dish = PLATE_MASK.find_key(combined)
			return dish if dish != null else Item.EMPTY
	return Item.EMPTY


func lose_food(actor: int) -> void:
	var item := held_item(actor)
	if item in [Item.EMPTY, Item.DIRTY_PLATES]:
		return
	hands[actor] = Item.PLATE if item in PLATE_MASK else (Item.POT if item in POTS else _empty_vessel(item))
	pot_times[actor] = 0
	if hands[actor] != item:
		food_discarded += 1


func _can_combine(slot: Slot, held: Item) -> bool:
	var surface := _surface_item(slot)
	return merge_plates(held, surface) != Item.EMPTY or _combined(held,surface) != Item.EMPTY or _combined(surface,held) != Item.EMPTY


func _can_fill(slot: Slot, held: Item) -> bool:
	return (held == grain and slot.item == Item.POT) or (held == Item.POT and _surface_item(slot) == grain)


func _empty_vessel(item: Item) -> Item:
	if item in FULL_POTS:
		return Item.POT
	if item in SKILLETS:
		return Item.SKILLET
	return Item.EMPTY


func _combine(actor:int,slot:Slot,held:Item) -> bool:
	if slot.kind not in [Kind.RANGE,Kind.COUNTER,Kind.PREP,Kind.PLATES,Kind.DRAIN,Kind.CRATE,Kind.PAN,Kind.FRYER]:
		return false
	if held == Item.POT and _surface_item(slot) == grain:
		slot.item = Item.EMPTY
		hands[actor] = loaded_pot()
		pot_times[actor] = 0
		return true
	var stack := slot.kind in [Kind.PLATES, Kind.DRAIN] and slot.item == Item.EMPTY and rack_count(slot) > 0
	var surface := _surface_item(slot)
	var result := merge_plates(held, surface)
	if result != Item.EMPTY:
		hands[actor] = result
		slot.item = Item.PLATE
		slot.timer = 0
		return true
	result = _combined(held,surface)
	if result != Item.EMPTY:
		hands[actor] = result
		slot.item = _empty_vessel(surface)
		slot.timer = 0
		return true
	result = _combined(surface,held)
	if result == Item.EMPTY:
		return false
	if stack:
		_change_rack(slot, -1)
	if stack and _empty_vessel(held) == Item.EMPTY:
		hands[actor] = result
	else:
		slot.item = result
		hands[actor] = _empty_vessel(held)
		pot_times[actor] = 0
	return true


func loaded_pot() -> Item:
	return Item.PASTA_RAW if grain == Item.PASTA else Item.POT_RAW


# Hand placement and thrown food must create the same loaded vessel.
func place_item(slot: Slot, item: Item, elapsed_heat := 0.0) -> void:
	if slot.item == Item.POT:
		slot.item = loaded_pot()
	elif slot.item == Item.SKILLET:
		slot.item = PAN_FOOD[item]
	else:
		slot.item = item
	slot.timer = elapsed_heat if item in POTS or item in SKILLETS else 0.0


func accepts(id: StringName, item: Item) -> bool:
	var slot := slots[id]
	if slot.kind == Kind.FRYER:
		return slot.item == Item.EMPTY and item in FRY_FOOD
	if slot.item == Item.SKILLET:
		return item in PAN_FOOD
	if slot.kind == Kind.PAN:
		return slot.item == Item.EMPTY and item in SKILLETS
	if slot.item == Item.POT and item == grain:
		return true
	return slot.item == Item.EMPTY and (slot.kind == Kind.COUNTER or
			(slot.kind == Kind.PREP and _board_item(item)) or (slot.kind == Kind.STOVE and item in ROASTABLE) or (slot.kind == Kind.RANGE and item in POTS))


func can_use(actor: int, id: StringName) -> bool:
	var slot := slots[id]
	var held := held_item(actor)
	if held == Item.DIRTY_PLATES:
		return slot.kind in [Kind.SINK, Kind.RETURNS] or (
				slot.kind == Kind.COUNTER and slot.item in [Item.EMPTY, Item.DIRTY_PLATES])
	if slot.kind == Kind.RETURNS or slot.item == Item.DIRTY_PLATES:
		return held == Item.EMPTY and slot.stack > 0
	if _can_combine(slot,held) or _can_fill(slot,held):
		return true
	if held != Item.EMPTY and accepts(id, held):
		return true
	match slot.kind:
		Kind.CRATE:
			return held == Item.EMPTY
		Kind.PREP:
			return held == Item.EMPTY and _board_item(slot.item)
		Kind.FRYER:
			return held == Item.EMPTY and slot.item == Item.BURNT
		Kind.PAN, Kind.COUNTER, Kind.RANGE:
			return held == Item.EMPTY and slot.item != Item.EMPTY
		Kind.STOVE:
			return (slot.item == Item.BURNT and held == Item.EMPTY) or (
					slot.item in DISHES and _can_plate(held, slot.item))
		Kind.HATCH:
			return matching_order(held) >= 0
		Kind.PLATES, Kind.DRAIN:
			if slot.item != Item.EMPTY:
				return held == Item.EMPTY
			return held == Item.PLATE or (held == Item.EMPTY and rack_count(slot) > 0)
		Kind.SINK:
			return held == Item.EMPTY and slot.stack > 0
		Kind.TRASH:
			return held not in [Item.EMPTY,Item.PLATE,Item.POT,Item.SKILLET]
	return false


func action_hint(actor_id: int, station_id: StringName) -> String:
	var slot: Slot = slots.get(station_id)
	if slot == null:
		return ""
	var held := held_item(actor_id)
	if held == Item.DIRTY_PLATES:
		return "Place dirty plates" if can_use(actor_id, station_id) else "Bring dirty plates to the sink"
	if slot.kind == Kind.RETURNS or slot.item == Item.DIRTY_PLATES:
		if held != Item.EMPTY:
			return "Set down your held item first"
		return "Take dirty plates" if slot.stack else "Dirty plate return"
	if _can_combine(slot,held):
		return "Add to plate"
	if _can_fill(slot,held):
		return "Boil pasta" if grain == Item.PASTA else "Cook rice"
	match slot.kind:
		Kind.PAN, Kind.FRYER:
			if slot.item in CHOPPED:
				return "Cooking"
			if slot.kind == Kind.PAN:
				if slot.item == Item.EMPTY:
					return "Place pan"
				if slot.item in SKILLETS and held == Item.EMPTY:
					return "Take pan"
				if slot.item in FRYING:
					return "Cooking"
			if slot.item in HOT:
				return "Bring a clean plate"
			return "Take" if slot.item == Item.BURNT else "Fry chopped food"
		Kind.RANGE:
			return "Take pot" if slot.item else "Place pot"
		Kind.CRATE:
			return "Take " + ITEM_NAMES[slot.stock].to_lower() if held == Item.EMPTY else "Hands full"
		Kind.PREP:
			if slot.item in CHOPPABLE:
				return "Hold to chop" if held == Item.EMPTY else "Free your hands to chop"
			if held != Item.EMPTY and _board_item(held) and held not in CHOPPABLE:
				return "Set down item"
			return _transfer_hint(held, slot.item, CHOPPABLE, "Place ingredient, then keep holding to chop")
		Kind.STOVE:
			if slot.item in CHOPPED:
				return "Roasting. Bring a clean plate."
			if slot.item in DISHES:
				if _can_plate(held, slot.item):
					return "Plate the roast" if held == Item.PLATE else "Add roast to make a Dockside duo"
				return "That ingredient is already plated" if held in PLATE_MASK else "Bring a clean plate"
			return _transfer_hint(held, slot.item, CHOPPED, "Start roasting")
		Kind.HATCH:
			return "Serve " + ITEM_NAMES[held].to_lower() if matching_order(held) >= 0 else "Bring a plated dish with an active order"
		Kind.COUNTER:
			if held == Item.EMPTY and slot.item in SKILLETS:
				return "Take pan"
			if held == Item.EMPTY and slot.item in POTS:
				return "Take pot"
			return _transfer_hint(held, slot.item, [], "Set down item")
		Kind.TRASH:
			if held == Item.EMPTY or held == Item.PLATE:
				return "Waste chute"
			return "Discard food"
		Kind.PLATES, Kind.DRAIN:
			if slot.item != Item.EMPTY:
				return "Take" if held == Item.EMPTY else "Set down your held item first"
			if held == Item.PLATE:
				return "Return clean plate"
			if held != Item.EMPTY:
				return "Free your hands to take a plate"
			if rack_count(slot) > 0:
				return "Take a clean plate"
			if drained_plates > 0:
				return "Take a plate beside the sink"
			if clean_plates > 0:
				return "Take a plate from the rack"
			if awaiting_pickup > 0:
				return "Collect dirty plates at the return"
			if in_sink > 0:
				return "Wash a plate at the sink"
			return "All plates are in use"
		Kind.SINK:
			if not slot.stack and awaiting_pickup:
				return "Collect dirty plates at the return"
			if slot.stack == 0:
				return "No dishes to wash"
			return "Hold to wash a plate" if held == Item.EMPTY else "Free your hands to wash"
	return ""


func matching_order(item: Item) -> int:
	var components := PLATE_MASK.get(item,-1) as int
	if components <= 0:
		return -1
	for index in orders.size():
		if orders[index].recipe.components == components:
			return index
	return -1


func _can_plate(held: Item, roast: Item) -> bool:
	var on_plate := PLATE_MASK.get(held,-1) as int
	var component: int = ROAST_COMPONENTS[roast]
	return on_plate >= 0 and (on_plate & component) == 0


func _board_item(item: Item) -> bool:
	return item in CHOPPABLE or item in CHOPPED or item in PLATE_MASK or item in [Item.NORI, Item.WRAP, Item.NORI_RICE]


func _use_prep(actor_id: int, slot: Slot, held: Item) -> void:
	if slot.item == Item.EMPTY and _board_item(held):
		slot.item = held
		hands[actor_id] = Item.EMPTY
	elif slot.item not in CHOPPABLE and held == Item.EMPTY:
		hands[actor_id] = slot.item
		slot.item = Item.EMPTY
		slot.timer = 0.0


func _use_stove(actor_id: int, slot: Slot, held: Item) -> void:
	if slot.item == Item.EMPTY and held in ROASTABLE:
		slot.item = held
		hands[actor_id] = Item.EMPTY
	elif slot.item in DISHES and _can_plate(held, slot.item):
		var combined: int = PLATE_MASK.get(held,-1) as int | ROAST_COMPONENTS[slot.item]
		hands[actor_id] = PLATE_MASK.find_key(combined)
		slot.item = Item.EMPTY
		slot.timer = 0.0
	elif slot.item == Item.BURNT and held == Item.EMPTY:
		hands[actor_id] = Item.BURNT
		slot.item = Item.EMPTY
		slot.timer = 0.0


func _use_plate_rack(actor_id: int, slot: Slot, held: Item) -> void:
	if slot.item != Item.EMPTY:
		if held == Item.EMPTY:
			hands[actor_id] = slot.item
			slot.item = Item.EMPTY
	elif held == Item.EMPTY and rack_count(slot) > 0:
		_change_rack(slot, -1)
		hands[actor_id] = Item.PLATE
	elif held == Item.PLATE:
		_change_rack(slot, 1)
		hands[actor_id] = Item.EMPTY


func _advance_station(slot: Slot, step: float) -> void:
	match slot.kind:
		Kind.PREP:
			if slot.working and slot.item in CHOPPABLE:
				slot.timer += step
				if slot.timer >= rules.chop_time:
					slot.item = CHOPPED[CHOPPABLE.find(slot.item)]
		Kind.PAN, Kind.FRYER:
			var foods := FRYING if slot.kind == Kind.PAN else FRY_FOOD
			if slot.item in foods or slot.item in HOT:
				slot.timer += step
				if slot.timer >= heat_time(slot) + rules.burn_grace:
					slot.item = Item.PAN_BURNT if slot.kind == Kind.PAN else Item.BURNT
					food_burned += 1
				elif slot.timer >= rules.cook_time and slot.item in foods:
					slot.item = foods[slot.item]
		Kind.RANGE:
			if slot.item in BOILING or slot.item in FULL_POTS:
				slot.timer += step
				if slot.timer >= heat_time(slot) + rules.burn_grace:
					slot.item = Item.PASTA_BURNT if slot.item in [Item.PASTA_RAW, Item.PASTA_READY] else Item.POT_BURNT
					food_burned += 1
				elif slot.timer >= rules.boil_time and slot.item in BOILING:
					slot.item = BOILING[slot.item]
		Kind.STOVE:
			if slot.item in CHOPPED or slot.item in DISHES:
				slot.timer += step
				if slot.timer >= heat_time(slot) + rules.burn_grace:
					slot.item = Item.BURNT
					food_burned += 1
				elif slot.timer >= rules.cook_time and slot.item in CHOPPED:
					slot.item = DISHES[CHOPPED.find(slot.item)]
		Kind.SINK:
			if slot.working and slot.stack > 0:
				slot.timer += step
				while slot.stack > 0 and slot.timer >= rules.wash_time:
					slot.timer = slot.timer - rules.wash_time if slot.stack > 1 else 0.0
					dirty_plates -= 1
					slot.stack -= 1
					var output := _drain if _drain else _racks[0]
					output.stack += 1
					plates_washed += 1


func _transfer_hint(held: Item, surface: Item, inputs: Array, verb: String) -> String:
	if held == Item.EMPTY:
		return "Pick up " + ITEM_NAMES[surface].to_lower() if surface != Item.EMPTY else "Nothing to collect"
	if surface != Item.EMPTY:
		return "Set down your held item first"
	return verb if inputs.is_empty() or held in inputs else "Bring the right ingredient"


# Only visible orders lose patience. Process events in time order even when
# a long frame spans several expirations and releases.
func _update_orders(previous := 0.0) -> void:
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
	_refill_orders()


# Pull the next ticket forward when the rail empties. Replace missed tickets
# after the schedule ends so the delivery goal stays reachable until closing.
func _refill_orders() -> void:
	if orders.is_empty() and elapsed < rules.duration:
		var entry := rules.order_schedule[_next_order % rules.order_schedule.size()]
		orders.append(Ticket.new(rules.recipes[entry.y], elapsed + rules.ticket_lifetime))
		_next_order += 1


func _serve(actor_id: int, item: Item) -> void:
	var index := matching_order(item)
	if index < 0:
		_announce(actor_id, "No active order for that item")
		return
	var recipe := orders[index].recipe
	orders.remove_at(index)
	served_by_recipe[recipe] = served_by_recipe.get(recipe, 0) + 1
	hands[actor_id] = Item.EMPTY
	_return_plate()
	last_dish = item
	served += 1
	streak += 1
	best_streak = maxi(streak, best_streak)
	if practice:
		if rules.auto_plates:
			phase = Phase.FINISHED
		else:
			_practice_wash_target = plates_washed + 1
		_announce(actor_id, "Practice order served")
		return
	var award := rules.award(recipe.points, streak - 1)
	score += award
	_announce(actor_id, "Order served  +%d" % award)
	if served == rules.order_schedule.size():
		_finish_shift()
	else:
		_update_orders(elapsed)


func _finish_shift() -> void:
	unserved = orders.size()
	orders.clear()
	phase = Phase.FINISHED


func _announce(actor_id: int, message: String) -> void:
	notices[actor_id] = message
	_notice_deadlines[actor_id] = elapsed + 2.4
