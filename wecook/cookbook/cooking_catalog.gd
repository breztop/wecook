extends RefCounted
## Local workshop adapter. The graph is derived from shared item and pure food
## rules; it never creates a KitchenState, station scene, room or network peer.
const Food := preload("res://kitchen/rules/kitchen_food_rules.gd")
const Visual := preload("res://kitchen/world/food_visual_catalog.gd")
const I := Food.Item
const K := Food.Kind

var rules := Food.Rules.new()
var sources: Array[int] = []
var recipes: Array[Dictionary] = []
var edges: Array[Dictionary] = []
var _edge_keys: Dictionary = {}
var _plans: Dictionary = {}

func _init() -> void:
	for mask in Food.Recipe.VALID:
		var dish = Food.PLATE_MASK.find_key(mask)
		if dish == null or dish in [I.PLATED_PEPPER,I.PLATED_MUSHROOM,I.PLATED_DUO]:
			continue
		var recipe := Food.Recipe.new()
		recipe.components = mask
		recipe.title = Food.ITEM_NAMES[dish]
		rules.recipes.append(recipe)
		recipes.append({"item": int(dish), "mask": mask, "title": recipe.title, "group": _group(dish, mask)})
	for item in Food.RAW:
		if item == I.BAO_KNEADED:
			break
		sources.append(item)
	sources.append_array([I.PLATE, I.BOWL, I.TRAY_0, I.POT, I.SKILLET])
	_build_edges()
	# The existing old stove rules are not used by the campaign; do not
	# expose or repair their incompatible legacy indices in this feature.
	recipes.sort_custom(func(a,b):
		var order := ["Japanese","Seafood","Steam buns","Hot kitchen","Salads","Bakery & pastry"]
		return plan(a.item).size() < plan(b.item).size() if a.group==b.group else order.find(a.group)<order.find(b.group))

func _group(item: int, mask: int) -> String:
	if mask >= Food.Recipe.MANTOU:
		return "Steam buns"
	if mask >= Food.Recipe.STEAMED_CRAB or item == I.STEAMED_FISH_DISH or item == I.SHRIMP_SUSHI_DISH:
		return "Seafood"
	if item in [I.PIZZA_DISH, I.SALAMI_PIZZA_DISH, I.CHICKEN_PIZZA_DISH, I.PANCAKE_DISH, I.COCOA_PANCAKE_DISH, I.HONEY_CAKE_DISH, I.COCOA_CAKE_DISH, I.CARROT_CAKE_DISH, I.BEEF_DUMPLINGS_DISH, I.CARROT_DUMPLINGS_DISH, I.SHRIMP_DUMPLINGS_DISH]:
		return "Bakery & pastry"
	if item in [I.FISH_PLATE, I.SHRIMP_PLATE, I.FISH_ROLL, I.CUCUMBER_ROLL, I.DELUXE_ROLL_DISH]:
		return "Japanese"
	if item in [I.SALAD_DISH, I.TOMATO_SALAD_DISH, I.GARDEN_SALAD_DISH]:
		return "Salads"
	return "Hot kitchen"

func name_of(item: int) -> String:
	if item == I.TRAY_0:
		return tr("Pizza tray")
	if item in Food.CONTENTS or item in Food.TRAYS:
		var bits: int = Food.CONTENTS.get(item,Food.TRAYS.get(item,0))
		if bits:
			var components: PackedStringArray = []
			for input in Food.INPUTS:
				if bits & Food.INPUTS[input]:
					components.append(tr(Food.ITEM_NAMES[input]))
			return " + ".join(components)
	if item in Food.PLATE_MASK and Food.ITEM_NAMES[item] == "Partial plate":
		var mask: int = Food.PLATE_MASK[item]
		var parts: PackedStringArray = []
		for bit in Food.PLATE_PARTS.values():
			if bit > 0 and (bit & (bit - 1)) == 0 and (mask & bit):
				var source = Food.PLATE_PARTS.find_key(bit)
				parts.append(tr(Food.ITEM_NAMES[source]))
		return " + ".join(parts)
	return tr(Food.ITEM_NAMES[item])

func _add(inputs: Array, output: int, verb: String, seconds := 0.0, kind := -1, loaded := -1) -> void:
	if output == I.EMPTY or output in inputs:
		return
	var sorted := inputs.duplicate()
	sorted.sort()
	var key := str(sorted) + ":" + str(output) + ":" + verb
	if _edge_keys.has(key):
		return
	_edge_keys[key] = true
	edges.append({"inputs": sorted, "out": output, "verb": verb, "seconds": seconds, "kind": kind, "loaded": loaded})

func _timed(inputs: Array, initial: int, kind: int, seconds: float, verb: String) -> void:
	var slot := Food.Slot.new(kind, I.EMPTY)
	slot.item = initial
	slot.working = true
	Food.advance_food(slot, seconds + 0.001, rules)
	if slot.item != initial and slot.item not in Food.BURNT:
		_add(inputs, slot.item, verb, seconds, kind, initial)

func _build_edges() -> void:
	for raw in Food.CHOPPABLE:
		_timed([raw], raw, K.PREP, rules.chop_time, "Chop")
	for dirty in Food.RINSE_MAP:
		_timed([dirty], dirty, K.RINSE, Food.RINSE_TIME, "Rinse")
	for raw in Food.FRY_FOOD:
		_timed([raw], raw, K.FRYER, rules.cook_time, "Deep fry")
	for raw in Food.PAN_FOOD:
		_timed([raw, I.SKILLET], Food.PAN_FOOD[raw], K.PAN, rules.cook_time, "Pan fry")
	for grain in [I.RICE, I.PASTA]:
		_timed([grain, I.POT], Food.loaded_pot(grain), K.RANGE, rules.boil_time, "Boil")
	for base in Food.MIX:
		_timed([base], base, K.MIXER, rules.mix_time, "Mix")
	for base in Food.APPLIANCE:
		var kind: int = Food.APPLIANCE[base]
		var slot := Food.Slot.new(kind, I.EMPTY)
		var verb: String = {K.OVEN:"Bake", K.STEAM:"Steam", K.GRIDDLE:"Griddle", K.SOUP:"Simmer", K.SEAFOOD_GRILL:"Grill"}[kind]
		_timed([base], base, kind, Food.heat_time(slot,rules), verb)
	for base in Food.TRAYS.keys() + Food.CONTENTS.keys() + Food.MIX.values():
		for extra in Food.INPUTS:
			_add([base, extra], Food.assemble(base, extra, rules), "Combine")
	for base in Food.PLATE_MASK:
		for part in Food.PLATE_PARTS:
			_add([base,part], Food._combined(base,part,rules), "Plate")
		for part in Food.ROAST_COMPONENTS:
			if Food._can_plate(base, part):
				_add([base,part], Food._menu_plate(Food.PLATE_MASK[base] | Food.ROAST_COMPONENTS[part], rules), "Plate")
	for a in Food.PLATE_MASK:
		for b in Food.PLATE_MASK:
			if a < b:
				_add([a,b], Food.merge_plates(a,b,rules), "Combine plates")
	for base in Food.BAO_MIX_OUTPUT:
		_timed([base], base, K.BAO_MIX, rules.mix_time, "Knead" if base == I.FLOUR else "Mix filling")
	_timed([I.BAO_KNEADED], I.BAO_KNEADED, K.BAO_PROOF, Food.BAO_PROOF_TIME, "Proof")
	_timed([I.BAO_PROOFED], I.BAO_PROOFED, K.BAO_ROLL, Food.BAO_ROLL_TIME, "Roll wrapper")
	_timed([I.BAO_PROOFED], I.BAO_PROOFED, K.BAO_FORM, Food.BAO_FORM_TIME, "Shape")
	for a in Food.BAO_MIX_FIRST:
		for b in Food.BAO_MIX_FIRST:
			_add([a,b], Food.bao_pair(a,b), "Combine filling")
	for filling in Food.BAO_FILL:
		var slot := Food.Slot.new(K.BAO_FORM, I.EMPTY)
		slot.item = I.BAO_WRAPPER
		if Food.bao_can_use(slot,filling,rules):
			_add([I.BAO_WRAPPER,filling], Food.BAO_FILL[filling], "Wrap & shape", Food.BAO_FORM_TIME)
	# Rice and nori can be combined before plating; direct plated assembly
	# is also allowed by the very same plate mask rules.

func actions_for(items: Array[int]) -> Array[Dictionary]:
	var sorted := items.duplicate()
	sorted.sort()
	var result: Array[Dictionary] = []
	for edge in edges:
		if edge.inputs == sorted:
			result.append(edge)
	return result

func plan(target: int) -> Array[Dictionary]:
	if _plans.has(target):
		return _plans[target]
	# Positive costs and a fixed-point relaxation keep the graph acyclic even
	# when the shared rules expose multiple equivalent assembly sequences.
	var costs: Dictionary = {}
	var best: Dictionary = {}
	for raw in sources:
		# Prefer the dirty-to-clean chain for live lobster, crab and clam.
		if raw not in [I.LOBSTER_RAW,I.CRAB,I.CLAM_RAW]:
			costs[raw] = 0
	for _round in Food.ITEM_NAMES.size():
		var changed := false
		for edge in edges:
			var cost := 1
			for input in edge.inputs:
				if not costs.has(input):
					cost = -1
					break
				cost += costs[input]
			if cost >= 0 and cost < costs.get(edge.out, 100000):
				costs[edge.out] = cost
				best[edge.out] = edge
				changed = true
		if not changed:
			break
	var result: Array[Dictionary] = []
	if best.has(target):
		_expand(target,best,result)
	_plans[target] = result
	return result

func _expand(item: int, best: Dictionary, result: Array[Dictionary]) -> void:
	if not best.has(item):
		result.append({"inputs": [], "out": item, "verb": "Take", "seconds": 0.0})
		return
	var edge: Dictionary = best[item]
	for input in edge.inputs:
		_expand(input,best,result)
	result.append(edge)

func path_for(item: int) -> String:
	if item == I.PLATE:
		return "res://assets/equipment/containers/K_PLATE.glb"
	if item == I.SKILLET:
		return "res://assets/equipment/utensils/K_PAN.glb"
	if item == I.TRAY_0:
		return "res://assets/equipment/containers/K_TRAY.glb"
	return Visual.FOOD_PATHS.get(item,"")
