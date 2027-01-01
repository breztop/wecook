extends "res://kitchen/rules/kitchen_order_state.gd"

## Public state facade: stations, hands, interaction and inventory orchestration.
const FoodRules := preload("res://kitchen/rules/kitchen_food_rules.gd")
# Optional level-authority timing for a depleted live-catch station. Never serialized.
var catch_refill_step: Callable

static func _catch_point(stock: Item, epoch: int) -> Vector3:
	if epoch < 0 or stock == Item.DIRTY_CLAM:
		return Vector3.ZERO
	# Host stock timer advances once; integer pseudo-random hash avoids per-peer RNG.
	var bits: int = ((epoch+1)*1103515245+int(stock)*12345) & 0x7fffffff
	var angle: float = float((bits >> 11) % 8)*TAU/8.0
	return Vector3(cos(angle),0,sin(angle))*CATCH_RADIUS

static func catch_offset(slot: Slot) -> Vector3:
	if slot.kind != Kind.CATCH or slot.item == Item.EMPTY or slot.stock == Item.DIRTY_CLAM:
		return Vector3.ZERO
	var cycle: int = floori(slot.timer/CATCH_STEP)
	var fraction := smoothstep(0.0,1.0,clampf(fposmod(slot.timer,CATCH_STEP)/1.25,0.0,1.0))
	return _catch_point(slot.stock,cycle-1).lerp(_catch_point(slot.stock,cycle),fraction)

static func bao_pair(a: Item, b: Item) -> Item:
	return FoodRules.bao_pair(a, b)

func bao_can_use(slot: Slot, held: Item) -> bool:
	return FoodRules.bao_can_use(slot, held, rules)

func _bao_can_take(slot: Slot) -> bool:
	return FoodRules._bao_can_take(slot)

func _use_bao(actor: int, slot: Slot, held: Item) -> void:
	if not bao_can_use(slot, held):
		return
	if held == Item.EMPTY:
		if not _bao_can_take(slot):
			return
		hands[actor] = slot.item
		slot.item = Item.EMPTY
	elif slot.item == Item.EMPTY:
		slot.item = held
		hands[actor] = Item.EMPTY
	elif slot.kind == Kind.BAO_MIX:
		slot.item = bao_pair(slot.item, held)
		hands[actor] = Item.EMPTY
	elif slot.kind in [Kind.BAO_FORM, Kind.BAO_CRIMP]:
		slot.item = BAO_FILL[held]
		hands[actor] = Item.EMPTY
	slot.timer = 0.0

# Two idempotent side bits are serialized in the existing fixed-point timer.
# Host only derives side from the authoritative cook position; no client bit.
func bao_crimp_press(actor: int, id: StringName, side: int) -> bool:
	if phase != Phase.RUNNING or not hands.has(actor) or not slots.has(id):
		return false
	var slot := slots[id]
	if slot.kind != Kind.BAO_CRIMP or held_item(actor) != Item.EMPTY or slot.item not in BAO_RAW or side not in [1, 2]:
		return false
	var bits := int(slot.timer)
	if bits < 0 or bits >= 3:
		return false
	slot.timer = float(bits | side)
	return true

func bao_progress(slot: Slot) -> float:
	return FoodRules.bao_progress(slot, rules)

func bao_hint(slot: Slot) -> String:
	return FoodRules.bao_hint(slot)

func _advance_bao(slot: Slot, step: float) -> void:
	FoodRules._advance_bao(slot, step, rules)


var plates_washed := 0
var food_burned := 0
var food_discarded := 0
const UNLIMITED_DISPLAY := 6
var _racks: Array[Slot] = []
var _drain: Slot # fallback for legacy unpaired rule fixtures
var _drains: Array[Slot] = []
var _sinks: Array[Slot] = []
var _sink_outputs: Dictionary[Slot, Slot] = {}
var _returns: Slot
var dirty_hands: Dictionary[int, int] = {}
var drained_plates: int:
	get:
		var count := _drain.stack if _drains.is_empty() and _drain else 0
		for slot in _drains:
			count += slot.stack
		return count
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
		var count := 0
		for slot in _sinks:
			count += slot.stack
		return count
var dirty_plates := 0
var slots: Dictionary[StringName, Slot] = {}
var pot_times: Dictionary[int,float] = {}
var hands: Dictionary[int, Item] = {}
var notices: Dictionary[int, String] = {}
var _notice_deadlines: Dictionary[int, float] = {}
var grains: Array[int] = []
var _practice_wash_target := 0


func _init(level_rules: Rules) -> void:
	rules = level_rules
	for recipe in rules.recipes:
		if recipe and recipe.components & Recipe.PASTA:
			grains.append(Item.PASTA)
		if recipe and recipe.components & Recipe.RICE:
			grains.append(Item.RICE)


func register_station(id: StringName, kind: Kind, stock: Item) -> bool:
	if id.is_empty() or slots.has(id) or (kind == Kind.CRATE and stock not in RAW) or (kind == Kind.CATCH and not RINSE_MAP.has(stock)):
		return false
	slots[id] = Slot.new(kind, stock)
	match kind:
		Kind.PLATES:
			_racks.append(slots[id])
			_fill_racks()
		Kind.DRAIN:
			_drain = slots[id]
			_drains.append(slots[id])
		Kind.RETURNS:
			_returns = slots[id]
		Kind.SINK:
			_sinks.append(slots[id])
	return true


# Register authored sink/drain pairs after both stable station IDs exist.
# The mapping is static geometry, not new serialized state.
func register_sink_pair(sink_id: StringName, drain_id: StringName) -> bool:
	var sink: Slot = slots.get(sink_id)
	var drain: Slot = slots.get(drain_id)
	if sink == null or drain == null or sink.kind != Kind.SINK or drain.kind != Kind.DRAIN:
		return false
	_sink_outputs[sink] = drain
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


# One explicit inventory mutation for snapshot restore, business interactions
# and flight commits, including the matching held heat and dirty plate count.
func set_actor_inventory(actor: int,item: Item,heat := 0.0,units := 0) -> void:
	hands[actor] = item
	pot_times[actor] = heat
	dirty_hands[actor] = maxi(1,units) if item == Item.DIRTY_PLATES else 0


func flight_set_hand(actor: int, item: Item, heat: float) -> void:
	set_actor_inventory(actor,item,heat if item in POTS or item in SKILLETS else 0.0)



func flight_place(id: StringName, item: Item) -> void:
	place_item(slots[id], item)


func notice_for(actor_id: int) -> String:
	return notices.get(actor_id, "") if elapsed < _notice_deadlines.get(actor_id, 0.0) else ""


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
# A small local decision, never serialized and never supplied by a remote peer.
# Preview, hints and the authoritative command share this classification.
enum HandAction {
	REJECT, HOLD, CRIMP, BAO_TRANSFER, CATCH_TAKE, RINSE_PLACE, RINSE_TAKE,
	DIRTY_TRANSFER, PLATE_SWAP, SPECIAL, MERGE_PLATES, COMBINE,
	CRATE_TAKE, PREP_TRANSFER, STOVE_TRANSFER, SERVE, SURFACE_TAKE,
	SURFACE_PLACE, DISCARD, RACK_TRANSFER, MOVE_PLATFORM
}
const COMBINE_SURFACES := [
	Kind.RANGE, Kind.COUNTER, Kind.PREP, Kind.PLATES, Kind.DRAIN,
	Kind.CRATE, Kind.PAN, Kind.FRYER
]


func _dirty_action(slot: Slot, held: Item) -> HandAction:
	if held == Item.DIRTY_PLATES:
		var valid := slot.kind in [Kind.SINK, Kind.RETURNS] or (slot.kind == Kind.COUNTER and slot.item in [Item.EMPTY, Item.DIRTY_PLATES])
		return HandAction.DIRTY_TRANSFER if valid else HandAction.REJECT
	return HandAction.DIRTY_TRANSFER if held == Item.EMPTY and slot.stack > 0 else HandAction.REJECT


func _bao_action(slot: Slot, held: Item) -> HandAction:
	if not bao_can_use(slot, held):
		return HandAction.REJECT
	if held != Item.EMPTY or _bao_can_take(slot):
		return HandAction.BAO_TRANSFER
	if slot.kind == Kind.BAO_CRIMP and slot.item in BAO_RAW and int(slot.timer) < 3:
		return HandAction.CRIMP
	# Match the actual continuous work predicates, not merely an empty hand.
	var can_work := (slot.kind == Kind.BAO_MIX and BAO_MIX_OUTPUT.has(slot.item)) or (slot.kind == Kind.BAO_ROLL and slot.item == Item.BAO_PROOFED) or (slot.kind == Kind.BAO_FORM and (slot.item == Item.BAO_PROOFED or slot.item in BAO_RAW))
	return HandAction.HOLD if can_work else HandAction.REJECT


# Value-only food plan: x = operation, y = resolved item. Packing it alongside
# HandAction avoids allocations and repeated assembly/recipe lookup on a press.
enum FoodOp {
	NONE, JOIN_SLOT, JOIN_HAND, VESSEL_SWAP, DISCARD_CONTAINER, BURNT_TRAY,
	PLATE_COOKED, LOAD_APPLIANCE, FILL_HELD_POT, MERGE,
	COMBINE_HAND, COMBINE_SURFACE
}
const FOOD_TIMER_RESET := [
	FoodOp.JOIN_SLOT, FoodOp.JOIN_HAND, FoodOp.VESSEL_SWAP, FoodOp.BURNT_TRAY,
	FoodOp.PLATE_COOKED, FoodOp.LOAD_APPLIANCE, FoodOp.MERGE, FoodOp.COMBINE_HAND
]
const COOKING_APPLIANCES := [Kind.OVEN, Kind.STEAM, Kind.GRIDDLE, Kind.SOUP, Kind.SEAFOOD_GRILL]


func _decision(action: HandAction, food := Vector2i.ZERO) -> Vector3i:
	return Vector3i(action, food.x, food.y)


func _resolved_food_action(slot: Slot, held: Item) -> Vector3i:
	var special := _special_food_plan(slot, held)
	if special.x != FoodOp.NONE:
		return _decision(HandAction.SPECIAL, special)
	var combined := _combine_food_plan(slot, held)
	if combined.x == FoodOp.NONE:
		return _decision(HandAction.REJECT)
	return _decision(HandAction.MERGE_PLATES if combined.x == FoodOp.MERGE else HandAction.COMBINE, combined)


func _ordinary_action(slot: Slot, held: Item, id: StringName) -> HandAction:
	match slot.kind:
		Kind.CRATE:
			return HandAction.CRATE_TAKE if held == Item.EMPTY else HandAction.REJECT
		Kind.PREP:
			if held == Item.EMPTY and slot.item in CHOPPABLE:
				return HandAction.HOLD
			if (slot.item == Item.EMPTY and held != Item.EMPTY and _board_item(held)) or (held == Item.EMPTY and slot.item != Item.EMPTY):
				return HandAction.PREP_TRANSFER
		Kind.STOVE:
			if (slot.item == Item.EMPTY and held in ROASTABLE) or (slot.item in DISHES and _can_plate(held, slot.item)) or (slot.item == Item.BURNT and held == Item.EMPTY):
				return HandAction.STOVE_TRANSFER
		Kind.HATCH:
			return HandAction.SERVE if matching_order(held) >= 0 else HandAction.REJECT
		Kind.PAN, Kind.FRYER, Kind.RANGE, Kind.COUNTER:
			if held != Item.EMPTY:
				return HandAction.SURFACE_PLACE if accepts(id, held) else HandAction.REJECT
			var take := slot.item == Item.BURNT if slot.kind == Kind.FRYER else slot.item != Item.EMPTY
			return HandAction.SURFACE_TAKE if take else HandAction.REJECT
		Kind.TRASH:
			return HandAction.DISCARD if _can_discard(held) else HandAction.REJECT
		Kind.PLATES, Kind.DRAIN:
			if slot.item != Item.EMPTY:
				return HandAction.RACK_TRANSFER if held == Item.EMPTY else HandAction.REJECT
			if held == Item.PLATE or (held == Item.EMPTY and rack_count(slot) > 0):
				return HandAction.RACK_TRANSFER
		Kind.SINK:
			if held == Item.EMPTY and slot.stack > 0:
				return HandAction.HOLD
	return HandAction.REJECT


# A signed shift-clock timestamp shares the ordinary station snapshot.
# Zero = home; positive = travelling/docked; negative = returning/home.
const PLATFORM_MOVE_TIME := 3.5


static func platform_moving(command: float, seconds: float) -> bool:
	return command != 0.0 and seconds < absf(command) - 1.0 + PLATFORM_MOVE_TIME


static func platform_fraction(command: float, seconds: float) -> float:
	if command == 0.0:
		return 0.0
	var f := smoothstep(0.0, 1.0, clampf((seconds - absf(command) + 1.0) / PLATFORM_MOVE_TIME, 0.0, 1.0))
	return f if command > 0.0 else 1.0 - f


func resolve_hand_plan(actor: int, id: StringName) -> Vector3i:
	var slot: Slot = slots.get(id)
	if slot == null:
		return _decision(HandAction.REJECT)
	var held := held_item(actor)
	if slot.kind == Kind.PLATFORM_SWITCH:
		return _decision(HandAction.REJECT if platform_moving(slot.timer, elapsed) else HandAction.MOVE_PLATFORM)
	if slot.kind in BAO_KINDS:
		return _decision(_bao_action(slot, held))
	if slot.kind == Kind.CATCH:
		return _decision(HandAction.CATCH_TAKE if held == Item.EMPTY and slot.item == slot.stock and RINSE_MAP.has(slot.item) else HandAction.REJECT)
	if slot.kind == Kind.RINSE:
		if held == Item.EMPTY and RINSE_MAP.has(slot.item):
			return _decision(HandAction.HOLD)
		if held == Item.EMPTY and slot.item in RINSE_MAP.values():
			return _decision(HandAction.RINSE_TAKE)
		return _decision(HandAction.RINSE_PLACE if slot.item == Item.EMPTY and RINSE_MAP.has(held) else HandAction.REJECT)
	if held == Item.DIRTY_PLATES or slot.kind == Kind.RETURNS or slot.item == Item.DIRTY_PLATES:
		return _decision(_dirty_action(slot, held))
	if can_exchange_plate(slot, held):
		return _decision(HandAction.PLATE_SWAP)
	var food := _resolved_food_action(slot, held)
	return food if food.x != HandAction.REJECT else _decision(_ordinary_action(slot, held, id))


func resolve_hand(actor: int, id: StringName) -> HandAction:
	return resolve_hand_plan(actor, id).x as HandAction


func _can_discard(held: Item) -> bool:
	return ((held in SKILLETS or held in POTS) and held not in [Item.SKILLET, Item.POT]) or held in [Item.BURNT, Item.BAO_BURNT, Item.NORI_RICE] or held in BAO_HOT or held in HOT or held in RAW or held in CHOPPED or (held in PLATE_MASK and held != Item.PLATE)


func _discard(actor: int, held: Item) -> void:
	if (held in SKILLETS or held in POTS) and held not in [Item.SKILLET, Item.POT]:
		hands[actor] = Item.POT if held in POTS else Item.SKILLET
		pot_times[actor] = 0
	elif held in PLATE_MASK and held != Item.PLATE:
		hands[actor] = Item.PLATE
		_announce(actor, "Food discarded")
	else:
		hands[actor] = Item.EMPTY
		_announce(actor, "Food discarded")
	food_discarded += 1


# Compatibility entry point for gameplay tests and existing level code.
func interact(actor_id: int, station_id: StringName) -> void:
	if phase != Phase.RUNNING or not hands.has(actor_id) or not slots.has(station_id):
		return
	var decision := resolve_hand_plan(actor_id, station_id)
	var action := decision.x as HandAction
	if action == HandAction.REJECT:
		_announce(actor_id, action_hint(actor_id, station_id, action))
		return
	apply_hand(actor_id, station_id, action, Vector2i(decision.y, decision.z))


# The controller calls this immediately after resolving current host state.
# Each branch performs the operation that the preview actually classified.
func apply_hand(actor_id: int, station_id: StringName, action: HandAction, food := Vector2i.ZERO) -> HandAction:
	if phase != Phase.RUNNING or not hands.has(actor_id) or not slots.has(station_id):
		return HandAction.REJECT
	var slot := slots[station_id]
	var held := held_item(actor_id)
	match action:
		HandAction.MOVE_PLATFORM:
			if slot.kind != Kind.PLATFORM_SWITCH or platform_moving(slot.timer, elapsed):
				return HandAction.REJECT
			slot.timer = (elapsed + 1.0) * (-1.0 if slot.timer > 0.0 else 1.0)
		HandAction.HOLD, HandAction.CRIMP:
			pass
		HandAction.BAO_TRANSFER:
			_use_bao(actor_id, slot, held)
		HandAction.CATCH_TAKE, HandAction.RINSE_TAKE:
			hands[actor_id] = slot.item
			slot.item = Item.EMPTY
			slot.timer = 0
		HandAction.RINSE_PLACE:
			place_item(slot, held)
			hands[actor_id] = Item.EMPTY
		HandAction.DIRTY_TRANSFER:
			_move_dirty_stack(actor_id, slot, held)
		HandAction.PLATE_SWAP:
			hands[actor_id] = slot.item
			slot.item = Item.PLATE
			slot.timer = 0.0
			pot_times[actor_id] = 0.0
		HandAction.SPECIAL, HandAction.COMBINE, HandAction.MERGE_PLATES:
			# Normal authority passes its already-computed plan; the fallback
			# keeps existing internal callers compatible.
			var plan := food
			if plan.x == FoodOp.NONE:
				plan = _special_food_plan(slot, held) if action == HandAction.SPECIAL else _combine_food_plan(slot, held)
			if not _apply_food_plan(actor_id, slot, held, plan):
				return HandAction.REJECT
		HandAction.CRATE_TAKE:
			hands[actor_id] = slot.stock
		HandAction.PREP_TRANSFER:
			_use_prep(actor_id, slot, held)
		HandAction.STOVE_TRANSFER:
			_use_stove(actor_id, slot, held)
		HandAction.SERVE:
			_serve(actor_id, held)
		HandAction.SURFACE_TAKE:
			hands[actor_id] = slot.item
			pot_times[actor_id] = slot.timer
			slot.item = Item.EMPTY
			slot.timer = 0
		HandAction.SURFACE_PLACE:
			place_item(slot, held, pot_times.get(actor_id, 0.0))
			hands[actor_id] = Item.EMPTY
		HandAction.DISCARD:
			_discard(actor_id, held)
		HandAction.RACK_TRANSFER:
			_use_plate_rack(actor_id, slot, held)
		_:
			return HandAction.REJECT
	return action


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
	return FoodRules._combined(plate, ingredient, rules)


func rack_count(slot: Slot) -> int:
	if slot.kind == Kind.PLATES and rules.plate_stock == 0:
		return UNLIMITED_DISPLAY
	return slot.stack


func _change_rack(slot: Slot, delta: int) -> void:
	if slot.kind != Kind.PLATES or rules.plate_stock > 0:
		slot.stack += delta


func heat_time(slot: Slot) -> float:
	return FoodRules.heat_time(slot, rules)


func remaining_heat(slot:Slot,with_grace:=false)->float:
	return FoodRules.remaining_heat(slot,rules,with_grace)


func _surface_item(slot: Slot) -> Item:
	if slot.kind == Kind.CRATE:
		return slot.stock
	if slot.kind in [Kind.PLATES, Kind.DRAIN] and slot.item == Item.EMPTY and rack_count(slot) > 0:
		return Item.PLATE
	return slot.item


func merge_plates(a: Item, b: Item) -> Item:
	return FoodRules.merge_plates(a, b, rules)


func lose_food(actor: int) -> void:
	var item := held_item(actor)
	if item in [Item.EMPTY, Item.DIRTY_PLATES]:
		return
	hands[actor] = Item.TRAY_0 if on_tray(item) else Item.BOWL if bowl(item) else Item.PLATE if item in PLATE_MASK else (Item.POT if item in POTS else _empty_vessel(item))
	pot_times[actor] = 0
	if hands[actor] != item:
		food_discarded += 1


func assemble(base: Item, extra: Item) -> Item:
	return FoodRules.assemble(base, extra, rules)


func bowl(item: Item) -> bool:
	return FoodRules.bowl(item)


static func on_tray(item: Item) -> bool:
	return FoodRules.on_tray(item)


# Pure assembly plans preserve each device's permitted direction. The
# resulting item is calculated once rather than in both validate and apply.
func _assembly_plan(slot: Slot, held: Item) -> Vector2i:
	if slot.kind == Kind.PIZZA_TRAY:
		if slot.item == Item.EMPTY or held == Item.EMPTY:
			return Vector2i(FoodOp.VESSEL_SWAP, 0) if on_tray(held) or on_tray(slot.item) else Vector2i.ZERO
		var joined := assemble(slot.item, held)
		return Vector2i(FoodOp.JOIN_SLOT, joined) if joined != Item.EMPTY else Vector2i.ZERO
	if slot.kind not in [Kind.COUNTER, Kind.PREP, Kind.MIXER]:
		return Vector2i.ZERO
	var tray := on_tray(slot.item) or on_tray(held)
	if not tray or slot.kind == Kind.COUNTER:
		var joined := assemble(slot.item, held)
		if joined != Item.EMPTY:
			return Vector2i(FoodOp.JOIN_SLOT, joined)
	if slot.kind == Kind.COUNTER or (tray and slot.kind == Kind.PREP):
		var joined := assemble(held, slot.item)
		if joined != Item.EMPTY:
			return Vector2i(FoodOp.JOIN_HAND, joined)
	if not tray and slot.kind == Kind.MIXER and ((held == Item.EMPTY and slot.item != Item.EMPTY) or (slot.item == Item.EMPTY and bowl(held))):
		return Vector2i(FoodOp.VESSEL_SWAP, 0)
	return Vector2i.ZERO


func _appliance_plan(slot: Slot, held: Item) -> Vector2i:
	if slot.kind == Kind.OVEN and slot.item in [Item.TRAY_0, Item.BURNT_TRAY]:
		if held != Item.EMPTY:
			return Vector2i.ZERO
		return Vector2i(FoodOp.BURNT_TRAY if slot.item == Item.BURNT_TRAY else FoodOp.VESSEL_SWAP, 0)
	if slot.kind not in COOKING_APPLIANCES:
		return Vector2i.ZERO
	if slot.item == Item.EMPTY and APPLIANCE.get(held) == slot.kind:
		return Vector2i(FoodOp.LOAD_APPLIANCE, Item.BOWL if bowl(held) else Item.EMPTY)
	if held == Item.PLATE and slot.item in COOKED.values():
		var result = PLATE_MASK.find_key(PLATE_PARTS[slot.item])
		return Vector2i(FoodOp.PLATE_COOKED, result) if result != null else Vector2i.ZERO
	if held == Item.EMPTY and slot.item in [Item.BURNT, Item.BAO_BURNT]:
		return Vector2i(FoodOp.VESSEL_SWAP, 0)
	return Vector2i.ZERO


func _special_food_plan(slot: Slot, held: Item) -> Vector2i:
	if slot.kind in [Kind.PIZZA_TRAY, Kind.COUNTER, Kind.PREP, Kind.MIXER]:
		return _assembly_plan(slot, held)
	if slot.kind in COOKING_APPLIANCES:
		return _appliance_plan(slot, held)
	if slot.kind == Kind.TRASH and ((on_tray(held) and held != Item.TRAY_0) or held in CONTENTS or held in MIX.values()) and held != Item.BOWL:
		return Vector2i(FoodOp.DISCARD_CONTAINER, Item.BOWL if bowl(held) else Item.TRAY_0)
	return Vector2i.ZERO


func _combine_food_plan(slot: Slot, held: Item) -> Vector2i:
	if slot.kind not in COMBINE_SURFACES:
		return Vector2i.ZERO
	var surface := _surface_item(slot)
	if held == Item.POT and surface in grains:
		return Vector2i(FoodOp.FILL_HELD_POT, loaded_pot(surface))
	var result := merge_plates(held, surface)
	if result != Item.EMPTY:
		return Vector2i(FoodOp.MERGE, result)
	result = _combined(held, surface)
	if result != Item.EMPTY:
		return Vector2i(FoodOp.COMBINE_HAND, result)
	result = _combined(surface, held)
	if result != Item.EMPTY:
		return Vector2i(FoodOp.COMBINE_SURFACE, result)
	return Vector2i.ZERO


func _apply_food_plan(actor: int, slot: Slot, held: Item, plan: Vector2i) -> bool:
	var result := plan.y as Item
	match plan.x:
		FoodOp.JOIN_SLOT:
			slot.item = result
			hands[actor] = Item.EMPTY
		FoodOp.JOIN_HAND:
			hands[actor] = result
			slot.item = Item.EMPTY
		FoodOp.VESSEL_SWAP:
			hands[actor] = slot.item
			slot.item = held
		FoodOp.DISCARD_CONTAINER:
			hands[actor] = result
			food_discarded += 1
		FoodOp.BURNT_TRAY:
			hands[actor] = Item.TRAY_0
			slot.item = Item.EMPTY
		FoodOp.PLATE_COOKED:
			hands[actor] = result
			slot.item = Item.TRAY_0 if on_tray(COOKED.find_key(slot.item)) else Item.EMPTY
		FoodOp.LOAD_APPLIANCE:
			slot.item = held
			hands[actor] = result
		FoodOp.FILL_HELD_POT:
			hands[actor] = result
			slot.item = Item.EMPTY
			pot_times[actor] = 0
		FoodOp.MERGE:
			hands[actor] = result
			slot.item = Item.PLATE
		FoodOp.COMBINE_HAND:
			hands[actor] = result
			slot.item = _empty_vessel(_surface_item(slot))
		FoodOp.COMBINE_SURFACE:
			var stack := slot.kind in [Kind.PLATES, Kind.DRAIN] and slot.item == Item.EMPTY and rack_count(slot) > 0
			var vessel := _empty_vessel(held)
			if stack:
				_change_rack(slot, -1)
			if stack and vessel == Item.EMPTY:
				hands[actor] = result
			else:
				slot.item = result
				hands[actor] = vessel
				pot_times[actor] = 0
		_:
			return false
	# Preserve the distinct timer / vessel reset semantics of every operation.
	if plan.x in FOOD_TIMER_RESET:
		slot.timer = 0.0
	return true


# Compatibility helpers delegate to the same pure decision as hand input.
func special_use(slot: Slot, held: Item) -> bool:
	return _special_food_plan(slot, held).x != FoodOp.NONE


func _process_food(actor: int, slot: Slot, held: Item) -> bool:
	return _apply_food_plan(actor, slot, held, _special_food_plan(slot, held))


func _can_combine(slot: Slot, held: Item) -> bool:
	return _combine_food_plan(slot, held).x in [FoodOp.MERGE, FoodOp.COMBINE_HAND, FoodOp.COMBINE_SURFACE]


func _can_fill(slot: Slot, held: Item) -> bool:
	return _combine_food_plan(slot, held).x == FoodOp.FILL_HELD_POT or (slot.kind in [Kind.PAN, Kind.RANGE, Kind.COUNTER] and held in grains and slot.item == Item.POT)


func _empty_vessel(item: Item) -> Item:
	return FoodRules._empty_vessel(item)


func _combine(actor: int, slot: Slot, held: Item) -> bool:
	return _apply_food_plan(actor, slot, held, _combine_food_plan(slot, held))


func loaded_pot(grain: Item) -> Item:
	return FoodRules.loaded_pot(grain)


# Hand placement and thrown food must create the same loaded vessel.
func place_item(slot: Slot, item: Item, elapsed_heat := 0.0) -> void:
	if slot.item == Item.POT:
		slot.item = loaded_pot(item)
	elif slot.item == Item.SKILLET:
		slot.item = PAN_FOOD[item]
	else:
		slot.item = item
	slot.timer = elapsed_heat if item in POTS or item in SKILLETS else 0.0


func accepts(id: StringName, item: Item) -> bool:
	var slot := slots[id]
	if slot.kind == Kind.RINSE:
		return slot.item == Item.EMPTY and RINSE_MAP.has(item)
	if slot.kind == Kind.FRYER:
		return slot.item == Item.EMPTY and item in FRY_FOOD
	if slot.item == Item.SKILLET:
		return item in PAN_FOOD
	if slot.kind == Kind.PAN:
		return slot.item == Item.EMPTY and item in SKILLETS
	if slot.item == Item.POT and item in grains:
		return true
	return slot.item == Item.EMPTY and (slot.kind == Kind.COUNTER or
			(slot.kind == Kind.PREP and _board_item(item)) or (slot.kind == Kind.STOVE and item in ROASTABLE) or (slot.kind == Kind.RANGE and item in POTS))


# An empty plate can exchange with any loaded plate on a normal countertop.
# This includes partially assembled dishes, but excludes bowls, cookware,
# dirty plates and empty plates. Both plates remain in the game's inventory.
func can_exchange_plate(slot: Slot, held: Item) -> bool:
	return slot.kind == Kind.COUNTER and held == Item.PLATE and int(PLATE_MASK.get(slot.item, 0)) > 0


# Optional mode-specific verb for a station whose kind is reused. All
# ordinary equipment keeps the standard shared touch controller labels.
func touch_action_label(actor:int,id:StringName)->String:
	var slot:Slot=slots.get(id)
	if slot==null:return ""
	# Continuous bao work can use the very same item ID before/after
	# the timer. The canonical action (not the item) decides the verb.
	# A filled wrapper is pressed, not picked up, until both side bits are set.
	if slot.kind==Kind.BAO_CRIMP and resolve_hand(actor,id)==HandAction.CRIMP:
		return "Press"
	if slot.kind in [Kind.BAO_MIX,Kind.BAO_ROLL,Kind.BAO_FORM]:
		if resolve_hand(actor,id)==HandAction.HOLD:
			match slot.kind:
				Kind.BAO_MIX:return "Mix" if slot.item == Item.GREEN_FILL_UNMIXED else "Knead"
				Kind.BAO_ROLL:return "Roll dough"
				Kind.BAO_FORM:return "Shape"
		return ""
	if slot.kind==Kind.STEAM and slot.item in BAO_HOT and resolve_hand(actor,id)==HandAction.SPECIAL:
		return "Plate"
	# Pizza tray loading, assembly and plating use the same existing
	# value-only FoodOp plan, including ordinary counter/board joins.
	var held:=held_item(actor)
	# Sliced food is assembled by the same canonical combine plan. Expose
	# plating only when the result is a real sliced ingredient on a plate.
	if (held in [Item.CUT_FISH,Item.CUT_SHRIMP,Item.CUT_CUCUMBER] and (slot.item==Item.PLATE or slot.kind in [Kind.PLATES,Kind.DRAIN])) or (held==Item.PLATE and slot.item in [Item.CUT_FISH,Item.CUT_SHRIMP,Item.CUT_CUCUMBER]):
		var plan:=resolve_hand_plan(actor,id)
		if plan.x==HandAction.COMBINE and plan.y in [FoodOp.COMBINE_HAND,FoodOp.COMBINE_SURFACE] and plan.z in [Item.FISH_PLATE,Item.SHRIMP_PLATE,Item.CUCUMBER_PLATE]:
			return "Plate"
	# Rice and sushi use exactly the shared resolved surface/hand plan.
	# A raw grain loading a real empty stove pot is not the same as
	# adding cooked rice or placing the empty vessel back on the range.
	if slot.kind==Kind.RANGE:
		if held in [Item.RICE,Item.PASTA] and slot.item==Item.POT and resolve_hand(actor,id)==HandAction.SURFACE_PLACE:
			return "Boil pasta" if held==Item.PASTA else "Cook rice"
		if held==Item.POT and slot.item==Item.EMPTY and resolve_hand(actor,id)==HandAction.SURFACE_PLACE:
			return "Return pot"
	if held in [Item.POT_READY,Item.FISH_PLATE,Item.FISH_NORI,Item.FISH_RICE,Item.CUCUMBER_PLATE,Item.CUCUMBER_NORI,Item.CUCUMBER_RICE,Item.PLATE,Item.NORI] or slot.item in [Item.POT_READY,Item.FISH_NORI,Item.FISH_RICE,Item.FISH_ROLL,Item.CUCUMBER_NORI,Item.CUCUMBER_RICE,Item.CUCUMBER_ROLL]:
		var plan:=resolve_hand_plan(actor,id)
		if plan.x==HandAction.PLATE_SWAP and slot.item in [Item.FISH_NORI,Item.FISH_RICE,Item.FISH_ROLL,Item.CUCUMBER_NORI,Item.CUCUMBER_RICE,Item.CUCUMBER_ROLL]:
			return "Swap"
		if plan.x==HandAction.COMBINE and plan.y in [FoodOp.COMBINE_HAND,FoodOp.COMBINE_SURFACE]:
			if plan.z in [Item.FISH_RICE,Item.FISH_ROLL,Item.CUCUMBER_RICE,Item.CUCUMBER_ROLL] and (held==Item.POT_READY or _surface_item(slot)==Item.POT_READY):
				return "Pour rice" if plan.y==FoodOp.COMBINE_SURFACE else "Add rice"
			if plan.z in [Item.FISH_NORI,Item.FISH_ROLL,Item.CUCUMBER_NORI,Item.CUCUMBER_ROLL] and (held==Item.NORI or _surface_item(slot)==Item.NORI):
				return "Add nori"
	if slot.kind==Kind.PAN and held==Item.PASTA_DISH and slot.item in HOT:
		var plan:=resolve_hand_plan(actor,id)
		if plan.x==HandAction.COMBINE and plan.y==FoodOp.COMBINE_HAND:
			return "Add topping"
	# Seafood work must expose the actual continuous rinse and steamer
	# operations. Loading and plating are never just generic Place.
	if slot.kind==Kind.RINSE and slot.item in [Item.DIRTY_CRAB,Item.DIRTY_LOBSTER] and resolve_hand(actor,id)==HandAction.HOLD:
		return "Rinse now"
	if slot.kind==Kind.STEAM:
		if held in [Item.CUT_CRAB,Item.LOBSTER_RAW] and resolve_hand_plan(actor,id).y==FoodOp.LOAD_APPLIANCE:
			return "Steam now"
		if slot.item in [Item.HOT_STEAMED_CRAB,Item.HOT_STEAMED_LOBSTER] and resolve_hand_plan(actor,id).y==FoodOp.PLATE_COOKED:
			return "Plate"
	if (on_tray(held) or on_tray(slot.item)) and slot.kind in [Kind.PIZZA_TRAY,Kind.COUNTER,Kind.PREP]:
		var plan:=resolve_hand_plan(actor,id)
		if plan.x==HandAction.SPECIAL and plan.y in [FoodOp.JOIN_SLOT,FoodOp.JOIN_HAND]:
			return "Add topping"
	if slot.kind==Kind.OVEN:
		var plan:=resolve_hand_plan(actor,id)
		if held in [Item.BASE_7,Item.BASE_15,Item.BASE_23] and plan.y==FoodOp.LOAD_APPLIANCE:
			return "Bake pizza"
		if slot.item in [Item.HOT_PIZZA,Item.HOT_SALAMI_PIZZA,Item.HOT_CHICKEN_PIZZA] and plan.y==FoodOp.PLATE_COOKED:
			return "Plate"
	# These plated dishes use the actual canonical counter action.
	# Swap/merge are not a generic Place; presentation only.
	if slot.kind!=Kind.COUNTER or slot.item not in [Item.FRIES_DISH,Item.NUGGETS_DISH,Item.COMBO_DISH,Item.MANTOU_DISH,Item.PORK_BAO_DISH,Item.PIZZA_DISH,Item.SALAMI_PIZZA_DISH,Item.CHICKEN_PIZZA_DISH,Item.STEAMED_CRAB_DISH,Item.STEAMED_LOBSTER_DISH,Item.FISH_PLATE,Item.SHRIMP_PLATE]:
		return ""
	match resolve_hand(actor,id):
		HandAction.MERGE_PLATES:return "Merge"
		HandAction.PLATE_SWAP:return "Swap"
	return ""


func can_use(actor: int, id: StringName) -> bool:
	return resolve_hand(actor, id) != HandAction.REJECT


# Shared presentation scope for the finite auto-return two-bun kitchen.
func _two_bun_auto_hint() -> bool:
	return rules.auto_plates and rules.plate_stock > 0 and rules.recipes.size() == 2 and rules.recipes.any(func(r):return r.components == Recipe.MANTOU) and rules.recipes.any(func(r):return r.components == Recipe.PORK_BAO)


func action_hint(actor_id: int, station_id: StringName, resolved := -1) -> String:
	var slot: Slot = slots.get(station_id)
	if slot == null:
		return ""
	var held := held_item(actor_id)
	var action: int = resolve_hand(actor_id, station_id) if resolved < 0 else resolved
	if slot.kind == Kind.PLATFORM_SWITCH:
		return "Platform moving" if platform_moving(slot.timer, elapsed) else "Move platform"
	if slot.kind in BAO_KINDS:
		# A chef holding the matching chopped ingredient adds it, while
		# an empty-handed chef can still recover the first ingredient.
		if slot.kind == Kind.BAO_MIX and action == HandAction.BAO_TRANSFER and bao_pair(slot.item, held) == Item.GREEN_FILL_UNMIXED:
			return "Add matching filling"
		# Keep legitimate Bao work/transfer cues, but refuse to advertise
		# an action the canonical resolver rejects for the held object.
		# Preserve the original introductory proof-rack guard as well.
		if held != Item.EMPTY and action == HandAction.REJECT:
			var intro_proof := slot.kind == Kind.BAO_PROOF and rules.auto_plates and rules.recipes.size() == 1 and rules.recipes[0].components == Recipe.MANTOU
			if slot.kind == Kind.BAO_CRIMP or intro_proof or _two_bun_auto_hint():
				return "Set down your held item first" if slot.item != Item.EMPTY else "Bring the right ingredient"
		return bao_hint(slot)
	# The two-bun auto-return kitchen needs the real steamer stage, rather
	# than a generic Prepare or an empty action hint at an active appliance.
	if slot.kind == Kind.STEAM and _two_bun_auto_hint():
		if slot.item == Item.EMPTY and held in BAO_RAW and action == HandAction.SPECIAL:
			return "Load an empty steamer"
		if slot.item in BAO_RAW and action == HandAction.REJECT and held in [Item.EMPTY, Item.PLATE]:
			return "Steaming · keep plate ready"
		if slot.item in BAO_HOT and held == Item.EMPTY and action == HandAction.REJECT and clean_plates > 0:
			return "Take plate for hot bun"
	if slot.kind == Kind.CATCH:
		return "Catch seafood" if slot.item != Item.EMPTY else "Waiting for seafood"
	if slot.kind == Kind.RINSE:
		if RINSE_MAP.has(slot.item):
			return "Hold to rinse"
		if slot.item in RINSE_MAP.values():
			return "Take clean seafood"
		return "Put dirty seafood in the rinse station"
	if held == Item.DIRTY_PLATES:
		return "Place dirty plates" if action == HandAction.DIRTY_TRANSFER else "Bring dirty plates to the sink"
	if slot.kind == Kind.RETURNS or slot.item == Item.DIRTY_PLATES:
		if held != Item.EMPTY:
			return "Set down your held item first"
		return "Take dirty plates" if slot.stack else "Dirty plate return"
	if slot.kind == Kind.PIZZA_TRAY:
		if not slot.item:
			if held != Item.EMPTY and action == HandAction.REJECT:
				return "Bring the right ingredient"
			return "Place pizza tray"
		if not held:
			return "Take pizza tray"
		return "Add topping" if action == HandAction.SPECIAL else "Check the toppings"
	if slot.kind == Kind.OVEN:
		if slot.item in [Item.TRAY_0, Item.BURNT_TRAY]:
			# Empty-handed chefs can recover the actual returned vessel;
			# a full hand cannot take it until it is freed.
			return "Set down your held item first" if action == HandAction.REJECT and held != Item.EMPTY else "Take pizza tray"
		if slot.item in COOKED.values():
			return "Add to plate" if held == Item.PLATE else "Bring a clean plate"
		if slot.item == Item.BURNT:
			return "Take"
		if slot.item:
			return "Baking"
		if on_tray(held):
			return "Bake pizza" if held in COOKED else "Check the toppings"
	if action == HandAction.PLATE_SWAP:
		return "Exchange plates"
	if action == HandAction.SPECIAL:
		return "Add to plate" if held == Item.PLATE else ("Pick up" if not held else "Prepare")
	if action == HandAction.MERGE_PLATES or (action == HandAction.COMBINE and not (held == Item.POT and _surface_item(slot) in grains)):
		return "Add to plate"
	if action == HandAction.COMBINE or (action == HandAction.SURFACE_PLACE and held in grains and slot.item == Item.POT):
		return "Boil pasta" if Item.PASTA in [held, _surface_item(slot)] else "Cook rice"
	match slot.kind:
		Kind.PAN, Kind.FRYER:
			if slot.item in CHOPPED:
				return "Cooking"
			if slot.kind == Kind.PAN:
				if slot.item == Item.PAN_BURNT and held != Item.EMPTY and action == HandAction.REJECT:
					return "Set down your held item first"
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
			if slot.item in [Item.PASTA_BURNT,Item.POT_BURNT] and held != Item.EMPTY and action == HandAction.REJECT:
				return "Set down your held item first"
			return "Take pot" if slot.item else "Place pot"
		Kind.CRATE:
			return "Take " + ITEM_NAMES[slot.stock].to_lower() if held == Item.EMPTY else "Hands full"
		Kind.PREP:
			if slot.item in CHOPPABLE:
				return ("Hold to roll dough" if slot.item == Item.DOUGH else "Hold to chop") if held == Item.EMPTY else "Free your hands to chop"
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


func _can_plate(held: Item, roast: Item) -> bool:
	return FoodRules._can_plate(held, roast)


func _board_item(item: Item) -> bool:
	return FoodRules._board_item(item)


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
	if slot.kind == Kind.CATCH and slot.item == Item.EMPTY and catch_refill_step.is_valid():
		step = catch_refill_step.call(slot, elapsed-step, elapsed)
	if slot.kind != Kind.SINK:
		if FoodRules.advance_food(slot, step, rules):
			food_burned += 1
		return
	if slot.working and slot.stack > 0:
		slot.timer += step
		while slot.stack > 0 and slot.timer >= rules.wash_time:
			slot.timer = slot.timer - rules.wash_time if slot.stack > 1 else 0.0
			dirty_plates -= 1
			slot.stack -= 1
			var output: Slot = _sink_outputs.get(slot, _drain)
			if output == null:
				output = _racks[0]
			output.stack += 1
			plates_washed += 1


func _transfer_hint(held: Item, surface: Item, inputs: Array, verb: String) -> String:
	if held == Item.EMPTY:
		return "Pick up " + ITEM_NAMES[surface].to_lower() if surface != Item.EMPTY else "Nothing to collect"
	if surface != Item.EMPTY:
		return "Set down your held item first"
	return verb if inputs.is_empty() or held in inputs else "Bring the right ingredient"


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
	if not rules.fixed_schedule and served == rules.order_schedule.size():
		_finish_shift()
	else:
		_update_orders(elapsed)


func _announce(actor_id: int, message: String) -> void:
	notices[actor_id] = message
	_notice_deadlines[actor_id] = elapsed + 2.4
