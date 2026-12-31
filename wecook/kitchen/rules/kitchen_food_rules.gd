extends "res://kitchen/rules/kitchen_food_catalog.gd"

## Pure item decisions and slot-local processing. No network, hands, scores,
## scene nodes or shared plate inventory are mutated here.

# COOKED is immutable; avoid rebuilding its values Array every station tick.
static var _cooked_ready: Array = COOKED.values()

static func bao_pair(a: Item, b: Item) -> Item:
	if (a == Item.CUT_BOK_CHOY and b == Item.CUT_MUSHROOM) or (b == Item.CUT_BOK_CHOY and a == Item.CUT_MUSHROOM):
		return Item.GREEN_FILL_UNMIXED
	if (a == Item.CUT_BEEF and b == Item.CUT_CARROT) or (b == Item.CUT_BEEF and a == Item.CUT_CARROT):
		return Item.BEEF_FILL_UNMIXED
	return Item.EMPTY


static func bao_can_use(slot: Slot, held: Item, rules: Rules) -> bool:
	match slot.kind:
		Kind.BAO_MIX:
			if slot.item == Item.EMPTY:
				return held == Item.FLOUR or held in BAO_MIX_FIRST
			if held == Item.EMPTY:
				return true # empty-hand hold: start/continue; take only when ready
			return bao_pair(slot.item, held) != Item.EMPTY
		Kind.BAO_PROOF:
			return (slot.item == Item.EMPTY and held == Item.BAO_KNEADED) or (held == Item.EMPTY and slot.item == Item.BAO_PROOFED)
		Kind.BAO_ROLL:
			return (slot.item == Item.EMPTY and held == Item.BAO_PROOFED) or (held == Item.EMPTY and slot.item != Item.EMPTY)
		Kind.BAO_CRIMP:
			if slot.item == Item.EMPTY:
				return held == Item.BAO_WRAPPER
			if slot.item == Item.BAO_WRAPPER and held in BAO_FILL:
				return held != Item.CUT_SPRING_ONION
			return held == Item.EMPTY
		Kind.BAO_FORM:
			if slot.item == Item.EMPTY:
				return held in [Item.BAO_PROOFED, Item.BAO_WRAPPER]
			if slot.item == Item.BAO_WRAPPER and held in BAO_FILL:
				return not rules.crimp_required or held == Item.CUT_SPRING_ONION
			return held == Item.EMPTY
	return false


static func _bao_can_take(slot: Slot) -> bool:
	match slot.kind:
		Kind.BAO_MIX:
			return slot.item in BAO_MIX_OUTPUT.values() or slot.item in BAO_MIX_FIRST
		Kind.BAO_PROOF:
			return slot.item == Item.BAO_PROOFED
		Kind.BAO_ROLL:
			return slot.item == Item.BAO_WRAPPER
		Kind.BAO_CRIMP:
			return slot.item == Item.BAO_WRAPPER or (slot.item in BAO_RAW and int(slot.timer) == 3)
		Kind.BAO_FORM:
			return slot.item == Item.BAO_WRAPPER or (slot.item in BAO_RAW and slot.timer >= BAO_FORM_TIME)
	return false


static func bao_progress(slot: Slot, rules: Rules) -> float:
	if slot.kind == Kind.BAO_CRIMP and slot.item in BAO_RAW:
		return 1.0 if int(slot.timer) == 3 else (0.5 if int(slot.timer) in [1,2] else 0.0)
	if slot.kind == Kind.BAO_MIX and slot.item in BAO_MIX_OUTPUT:
		return clampf(slot.timer / rules.mix_time, 0.0, 1.0)
	if slot.kind == Kind.BAO_PROOF and slot.item == Item.BAO_KNEADED:
		return clampf(slot.timer / BAO_PROOF_TIME, 0.0, 1.0)
	if slot.kind == Kind.BAO_ROLL and slot.item == Item.BAO_PROOFED:
		return clampf(slot.timer / BAO_ROLL_TIME, 0.0, 1.0)
	if slot.kind == Kind.BAO_FORM and (slot.item == Item.BAO_PROOFED or slot.item in BAO_RAW):
		return clampf(slot.timer / BAO_FORM_TIME, 0.0, 1.0)
	return 0.0


static func bao_hint(slot: Slot) -> String:
	if slot.item == Item.EMPTY:
		match slot.kind:
			Kind.BAO_MIX: return "Add flour or filling ingredients"
			Kind.BAO_PROOF: return "Add kneaded dough"
			Kind.BAO_ROLL: return "Add risen dough"
			Kind.BAO_FORM: return "Add risen dough or wrapper"
			Kind.BAO_CRIMP: return "Add wrapper"
	if _bao_can_take(slot):
		return "Add filling / pick up" if slot.kind in [Kind.BAO_FORM, Kind.BAO_CRIMP] and slot.item == Item.BAO_WRAPPER else "Ready to pick up"
	if slot.kind == Kind.BAO_CRIMP:
		match int(slot.timer):
			1: return "Press south side"
			2: return "Press north side"
		return "Press both sides"
	if slot.kind == Kind.BAO_PROOF:
		return "Proofing"
	if slot.kind == Kind.BAO_MIX:
		return "Hold to mix" if BAO_MIX_OUTPUT.has(slot.item) else "Add matching filling"
	return "Hold to form" if slot.kind == Kind.BAO_FORM else "Hold to roll"


static func _advance_bao(slot: Slot, step: float, rules: Rules) -> void:
	match slot.kind:
		Kind.BAO_MIX:
			if slot.working and BAO_MIX_OUTPUT.has(slot.item):
				slot.timer += step
				if slot.timer >= rules.mix_time:
					slot.item = BAO_MIX_OUTPUT[slot.item]
					slot.timer = 0.0
		Kind.BAO_PROOF:
			if slot.item == Item.BAO_KNEADED:
				slot.timer += step
				if slot.timer >= BAO_PROOF_TIME:
					slot.item = Item.BAO_PROOFED
					slot.timer = 0.0
		Kind.BAO_ROLL:
			if slot.working and slot.item == Item.BAO_PROOFED:
				slot.timer += step
				if slot.timer >= BAO_ROLL_TIME:
					slot.item = Item.BAO_WRAPPER
					slot.timer = 0.0
		Kind.BAO_FORM:
			if slot.working and (slot.item == Item.BAO_PROOFED or slot.item in BAO_RAW):
				slot.timer = minf(BAO_FORM_TIME, slot.timer + step)
				if slot.timer >= BAO_FORM_TIME and slot.item == Item.BAO_PROOFED:
					slot.item = Item.RAW_MANTOU


static func _combined(plate:Item, ingredient:Item, rules: Rules) -> Item:
	if plate not in PLATE_MASK or ingredient not in PLATE_PARTS:
		return Item.EMPTY
	var current:int = PLATE_MASK[plate]
	var added:int = PLATE_PARTS[ingredient]
	if current & added:
		return Item.EMPTY
	return _menu_plate(current | added, rules)


static func heat_time(slot: Slot, rules: Rules) -> float:
	if slot.kind == Kind.OVEN:
		return rules.bake_time
	if slot.kind == Kind.STEAM:
		return rules.steam_time
	return rules.boil_time if slot.kind in [Kind.RANGE, Kind.SOUP] else rules.cook_time


# Signed seconds until ready (or spoilage); presentation decides whether
# to clamp negatives. Same local slot clock and heat duration in every mode.
static func remaining_heat(slot:Slot,rules:Rules,with_grace:=false)->float:
	return heat_time(slot,rules)+(rules.burn_grace if with_grace else 0.0)-slot.timer


# Pure duration for progress presentation and automation readiness.
static func processing_duration(slot: Slot, rules: Rules) -> float:
	if slot.kind == Kind.SINK: return rules.wash_time if slot.stack else 0.0
	if slot.kind == Kind.PREP and slot.item in CHOPPABLE: return rules.chop_time
	if slot.kind == Kind.RINSE and slot.item in RINSE_MAP: return RINSE_TIME
	if slot.kind == Kind.MIXER and slot.item in MIX: return rules.mix_time
	if slot.kind == Kind.PAN and slot.item in FRYING or slot.kind == Kind.FRYER and slot.item in FRY_FOOD: return rules.cook_time
	if slot.kind == Kind.RANGE and slot.item in BOILING: return rules.boil_time
	if slot.item in COOKED and APPLIANCE.get(slot.item) == slot.kind: return heat_time(slot,rules)
	if slot.kind == Kind.BAO_MIX and slot.item in BAO_MIX_OUTPUT: return rules.mix_time
	if slot.kind == Kind.BAO_PROOF and slot.item == Item.BAO_KNEADED: return BAO_PROOF_TIME
	if slot.kind == Kind.BAO_ROLL and slot.item == Item.BAO_PROOFED: return BAO_ROLL_TIME
	if slot.kind == Kind.BAO_FORM and (slot.item in BAO_RAW or slot.item == Item.BAO_PROOFED) and slot.timer < BAO_FORM_TIME: return BAO_FORM_TIME
	return 0.0



static func merge_plates(a: Item, b: Item, rules: Rules) -> Item:
	var left: int = PLATE_MASK.get(a, 0)
	var right: int = PLATE_MASK.get(b, 0)
	if not left or not right or left & right:
		return Item.EMPTY
	return _menu_plate(left | right, rules)


# Preserve the existing first matching recipe / first matching mask semantics.
static func _menu_plate(mask: int, rules: Rules) -> Item:
	for recipe in rules.recipes:
		if (mask & recipe.components) == mask:
			var result = PLATE_MASK.find_key(mask)
			return result if result != null else Item.EMPTY
	return Item.EMPTY


static func assemble(base: Item, extra: Item, rules: Rules) -> Item:
	if base in MIX.values():
		base = MIX.find_key(base)
	var tray := on_tray(base)
	if (not tray and base not in CONTENTS) or extra not in INPUTS:
		return Item.EMPTY
	var mask: int = TRAYS[base] if tray else CONTENTS[base]
	var bit: int = INPUTS[extra]
	if mask & bit or tray != (bit < 32):
		return Item.EMPTY
	mask |= bit
	for formula in FORMULAS:
		if formula & mask != mask:
			continue
		for recipe in rules.recipes:
			if recipe.components == FORMULAS[formula]:
				var result = TRAYS.find_key(mask) if tray else CONTENTS.find_key(mask)
				return result if result != null else Item.EMPTY
	return Item.EMPTY


static func bowl(item: Item) -> bool:
	return item in MIX.values() or (item in CONTENTS and not (CONTENTS[item] & 1))


static func on_tray(item: Item) -> bool:
	return item in TRAYS


static func _empty_vessel(item: Item) -> Item:
	if item in FULL_POTS:
		return Item.POT
	if item in SKILLETS:
		return Item.SKILLET
	return Item.EMPTY


static func loaded_pot(grain: Item) -> Item:
	return Item.PASTA_RAW if grain == Item.PASTA else Item.POT_RAW


static func _can_plate(held: Item, roast: Item) -> bool:
	var on_plate := PLATE_MASK.get(held,-1) as int
	var component: int = ROAST_COMPONENTS[roast]
	return on_plate >= 0 and (on_plate & component) == 0


static func _board_item(item: Item) -> bool:
	return item in CHOPPABLE or item in CHOPPED or item in PLATE_MASK or item in [Item.NORI, Item.WRAP, Item.NORI_RICE]


## Returns true exactly once when a valid heating stage burns.
static func _advance_heat(slot: Slot, step: float, transitions: Dictionary, ready: Array, burnt: Item, seconds: float, grace: float) -> bool:
	if slot.item not in transitions and slot.item not in ready:
		return false
	slot.timer += step
	if slot.timer >= seconds + grace:
		slot.item = burnt
		return true
	if slot.timer >= seconds and slot.item in transitions:
		slot.item = transitions[slot.item]
	return false


static func advance_food(slot: Slot, step: float, rules: Rules) -> bool:
	if slot.kind in BAO_KINDS:
		_advance_bao(slot,step,rules)
		return false
	match slot.kind:
		Kind.CATCH:
			slot.timer += step
			if slot.item == Item.EMPTY and slot.timer >= CATCH_RESPAWN:
				slot.item = slot.stock
				slot.timer = 0.0
		Kind.RINSE:
			if slot.working and RINSE_MAP.has(slot.item):
				slot.timer += step
				if slot.timer >= RINSE_TIME:
					slot.item = RINSE_MAP[slot.item]
					slot.timer = 0.0
		Kind.MIXER:
			if slot.item in MIX:
				slot.timer += step
				if slot.timer >= rules.mix_time:
					slot.item = MIX[slot.item]
					slot.timer = 0
		Kind.OVEN, Kind.STEAM, Kind.GRIDDLE, Kind.SOUP, Kind.SEAFOOD_GRILL:
			var burnt := Item.BAO_BURNT if slot.item in BAO_RAW or slot.item in BAO_HOT else Item.BURNT_TRAY if on_tray(slot.item) or (slot.item in _cooked_ready and on_tray(COOKED.find_key(slot.item))) else Item.BURNT
			return _advance_heat(slot, step, COOKED, _cooked_ready, burnt, heat_time(slot, rules), rules.burn_grace)
		Kind.PREP:
			if slot.working and slot.item in CHOPPABLE:
				slot.timer += step
				if slot.timer >= rules.chop_time:
					slot.item = CHOPPED[CHOPPABLE.find(slot.item)]
		Kind.PAN, Kind.FRYER:
			var foods := FRYING if slot.kind == Kind.PAN else FRY_FOOD
			var burnt := Item.PAN_BURNT if slot.kind == Kind.PAN else Item.BURNT
			return _advance_heat(slot, step, foods, HOT, burnt, rules.cook_time, rules.burn_grace)
		Kind.RANGE:
			var burnt := Item.PASTA_BURNT if slot.item in [Item.PASTA_RAW, Item.PASTA_READY] else Item.POT_BURNT
			return _advance_heat(slot, step, BOILING, FULL_POTS, burnt, rules.boil_time, rules.burn_grace)
		Kind.STOVE:
			if slot.item in CHOPPED or slot.item in DISHES:
				slot.timer += step
				if slot.timer >= heat_time(slot, rules) + rules.burn_grace:
					slot.item = Item.BURNT
					return true
				elif slot.timer >= rules.cook_time and slot.item in CHOPPED:
					slot.item = DISHES[CHOPPED.find(slot.item)]
	return false
