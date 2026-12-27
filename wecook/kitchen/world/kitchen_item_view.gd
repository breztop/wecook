extends Node3D

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const PLATE := preload("res://assets/equipment/containers/K_PLATE.glb")
const DIRTY := preload("res://assets/equipment/containers/K_PLATE_DIRTY.glb")
const SKILLET := preload("res://assets/equipment/utensils/K_PAN.glb")
const FOOD_PATHS := {
	Item.PORK: "res://assets/ingredients/chunk/F_CHUNK_PORK_RAW.glb",
	Item.CUT_PORK: "res://assets/ingredients/chunk/F_CHUNK_PORK_CUT.glb",
	Item.BOK_CHOY: "res://assets/ingredients/leaf/F_LEAF_BOK_CHOY_RAW.glb",
	Item.CUT_BOK_CHOY: "res://assets/ingredients/leaf/F_LEAF_BOK_CHOY_CUT.glb",
	Item.SPRING_ONION: "res://assets/ingredients/leaf/F_LEAF_SPRING_ONION_RAW.glb",
	Item.CUT_SPRING_ONION: "res://assets/ingredients/leaf/F_LEAF_SPRING_ONION_CUT.glb",
	Item.BAO_KNEADED: "res://assets/dishes/bao/bao_kneaded.tscn",
	Item.BAO_PROOFED: "res://assets/dishes/bao/bao_proofed.tscn",
	Item.BAO_WRAPPER: "res://assets/dishes/bao/bao_wrapper.tscn",
	Item.GREEN_FILL_UNMIXED: "res://assets/dishes/bao/green_fill_unmixed.tscn",
	Item.GREEN_FILL: "res://assets/dishes/bao/green_fill.tscn",
	Item.BEEF_FILL_UNMIXED: "res://assets/dishes/bao/beef_fill_unmixed.tscn",
	Item.BEEF_FILL: "res://assets/dishes/bao/beef_fill.tscn",
	Item.RAW_MANTOU: "res://assets/dishes/bao/raw_mantou.tscn",
	Item.HOT_MANTOU: "res://assets/dishes/bao/hot_mantou.tscn",
	Item.MANTOU_DISH: "res://assets/dishes/bao/mantou_dish.tscn",
	Item.RAW_PORK_BAO: "res://assets/dishes/bao/raw_pork_bao.tscn",
	Item.HOT_PORK_BAO: "res://assets/dishes/bao/hot_pork_bao.tscn",
	Item.PORK_BAO_DISH: "res://assets/dishes/bao/pork_bao_dish.tscn",
	Item.RAW_GREEN_BAO: "res://assets/dishes/bao/raw_green_bao.tscn",
	Item.HOT_GREEN_BAO: "res://assets/dishes/bao/hot_green_bao.tscn",
	Item.GREEN_BAO_DISH: "res://assets/dishes/bao/green_bao_dish.tscn",
	Item.RAW_BEEF_CARROT_BAO: "res://assets/dishes/bao/raw_beef_carrot_bao.tscn",
	Item.HOT_BEEF_CARROT_BAO: "res://assets/dishes/bao/hot_beef_carrot_bao.tscn",
	Item.BEEF_CARROT_BAO_DISH: "res://assets/dishes/bao/beef_carrot_bao_dish.tscn",
	Item.RAW_SHRIMP_BAO: "res://assets/dishes/bao/raw_shrimp_bao.tscn",
	Item.HOT_SHRIMP_BAO: "res://assets/dishes/bao/hot_shrimp_bao.tscn",
	Item.SHRIMP_BAO_DISH: "res://assets/dishes/bao/shrimp_bao_dish.tscn",
	Item.RAW_SCALLION_ROLL: "res://assets/dishes/bao/raw_scallion_roll.tscn",
	Item.HOT_SCALLION_ROLL: "res://assets/dishes/bao/hot_scallion_roll.tscn",
	Item.SCALLION_ROLL_DISH: "res://assets/dishes/bao/scallion_roll_dish.tscn",
	Item.BAO_BURNT: "res://assets/dishes/bao/bao_burnt.tscn",

	Item.DIRTY_FISH: "res://assets/ingredients/live/fish_live_visual.tscn",
	Item.DIRTY_SHRIMP: "res://assets/ingredients/live/prawn_live_visual.tscn",
	Item.SQUID_RAW: "res://assets/ingredients/sweep/F_SWEEP_SQUID_RAW.glb",
	Item.CUT_SQUID: "res://assets/ingredients/sweep/F_SWEEP_SQUID_CUT.glb",
	Item.SCALLOP_RAW: "res://assets/ingredients/sweep/F_SWEEP_SCALLOP_RAW.glb",
	Item.HOT_STEAMED_LOBSTER: "res://assets/ingredients/sweep/F_SWEEP_LOBSTER_COOK.tscn",
	Item.STEAMED_LOBSTER_DISH: "res://assets/dishes/seafood/steamed_lobster_visual.tscn",
	Item.HOT_CLAM_SOUP: "res://assets/dishes/seafood/DA_SEAFOOD_CLAM_SOUP_CONTENT.tscn",
	Item.CLAM_SOUP_DISH: "res://assets/dishes/seafood/clam_soup_visual.tscn",
	Item.HOT_GARLIC_SCALLOPS: "res://assets/ingredients/sweep/F_SWEEP_SCALLOP_COOK.glb",
	Item.GARLIC_SCALLOPS_DISH: "res://assets/dishes/seafood/garlic_scallops_visual.tscn",
	Item.HOT_GRILLED_SQUID: "res://assets/ingredients/sweep/F_SWEEP_SQUID_COOK.glb",
	Item.GRILLED_SQUID_DISH: "res://assets/dishes/seafood/grilled_squid_visual.tscn",

	Item.SHRIMP_SUSHI_DISH: "res://assets/dishes/variants/D_V_PRAWN_SUSHI.tscn",
	Item.LOBSTER_RAW: "res://assets/ingredients/sweep/F_SWEEP_LOBSTER_RAW.tscn",
	Item.CLAM_RAW: "res://assets/ingredients/sweep/F_SWEEP_CLAM_RAW.glb",
	Item.DIRTY_LOBSTER: "res://assets/ingredients/live/lobster_live_visual.tscn",
	Item.DIRTY_CRAB: "res://assets/ingredients/live/crab_live_visual.tscn",
	Item.DIRTY_CLAM: "res://assets/ingredients/live/clam_live_visual.tscn",
	Item.CRAB: "res://assets/ingredients/sweep/F_SWEEP_CRAB_RAW.tscn",
	Item.CUT_CRAB: "res://assets/ingredients/sweep/F_SWEEP_CRAB_CUT.glb",
	Item.HOT_STEAMED_CRAB: "res://assets/ingredients/sweep/F_SWEEP_CRAB_COOK.tscn",
	Item.STEAMED_CRAB_DISH: "res://assets/dishes/seafood/steamed_crab_visual.tscn",
	Item.BUN: "res://assets/ingredients/sheet/F_SHEET_SLICED_BUN_RAW.glb",
	Item.CHEESE: "res://assets/ingredients/chunk/F_CHUNK_CHEESE_RAW.glb",
	Item.CUT_CHEESE: "res://assets/ingredients/chunk/F_CHUNK_CHEESE_CUT.glb",
	Item.DOUGH: "res://assets/ingredients/dough/F_DOUGH_DOUGH_RAW.glb",
	Item.CUT_DOUGH: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.SAUSAGE: "res://assets/ingredients/sweep/F_SWEEP_SAUSAGE_RAW.glb",
	Item.CUT_SAUSAGE: "res://assets/ingredients/sweep/F_SWEEP_SAUSAGE_CUT.glb",
	Item.FLOUR: "res://assets/ingredients/grain/F_GRAIN_FLOUR_RAW.glb",
	Item.EGG: "res://assets/ingredients/bulb/F_BULB_EGG_RAW.glb",
	Item.HONEY: "res://assets/ingredients/bottle/F_BOTTLE_HONEY_RAW.glb",
	Item.CUT_HONEY: "res://assets/ingredients/bottle/F_BOTTLE_HONEY_CUT.glb",
	Item.CARROT: "res://assets/ingredients/sweep/F_SWEEP_CARROT_RAW.glb",
	Item.CUT_CARROT: "res://assets/ingredients/sweep/F_SWEEP_CARROT_CUT.glb",
	Item.CHOCOLATE: "res://assets/ingredients/sheet/F_SHEET_CHOCOLATE_RAW.glb",
	Item.CUT_CHOCOLATE: "res://assets/ingredients/sheet/F_SHEET_CHOCOLATE_CUT.glb",
	Item.SEARED_CHICKEN: "res://assets/ingredients/chunk/F_CHUNK_CHICKEN_COOK.glb",
	Item.CHICKEN_WRAP_DISH: "res://assets/dishes/burrito/D_BURRITO_CHICKEN_BURRITO.tscn",
	Item.BURGER_DISH: "res://assets/dishes/burger/D_BURGER_BASIC_BURGER.tscn",
	Item.CHEESEBURGER_DISH: "res://assets/dishes/burger/D_BURGER_CHEESEBURGER.tscn",
	Item.GREEN_BURGER_DISH: "res://assets/dishes/burger/D_BURGER_CHEESEBURGER_LETTUCE.tscn",
	Item.GARDEN_BURGER_DISH: "res://assets/dishes/burger/D_BURGER_COMPLETE_BURGER.tscn",
	Item.DELUXE_ROLL_DISH: "res://assets/dishes/variants/D_V_FISH_AND_CUCUMBER_SUSHI.tscn",
	Item.PIZZA_DISH: "res://assets/dishes/pizza/D_PIZZA_MARGHERITA_PIZZA.glb",
	Item.HOT_PIZZA: "res://assets/dishes/pizza/D_PIZZA_MARGHERITA_PIZZA.glb",
	Item.RAW_PIZZA: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.SALAMI_PIZZA_DISH: "res://assets/dishes/pizza/D_PIZZA_PEPPERONI_PIZZA.tscn",
	Item.HOT_SALAMI_PIZZA: "res://assets/dishes/pizza/D_PIZZA_PEPPERONI_PIZZA.tscn",
	Item.RAW_SALAMI_PIZZA: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.CHICKEN_PIZZA_DISH: "res://assets/dishes/pizza/D_PIZZA_CHICKEN_PIZZA.tscn",
	Item.HOT_CHICKEN_PIZZA: "res://assets/dishes/pizza/D_PIZZA_CHICKEN_PIZZA.tscn",
	Item.RAW_CHICKEN_PIZZA: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.PANCAKE_DISH: "res://assets/dishes/pancake/D_PANCAKE_PANCAKE.tscn",
	Item.HOT_PANCAKE: "res://assets/dishes/pancake/D_PANCAKE_PANCAKE.tscn",
	Item.RAW_PANCAKE: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.COCOA_PANCAKE_DISH: "res://assets/dishes/pancake/D_PANCAKE_CHOCOLATE_PANCAKE.tscn",
	Item.HOT_COCOA_PANCAKE: "res://assets/dishes/pancake/D_PANCAKE_CHOCOLATE_PANCAKE.tscn",
	Item.RAW_COCOA_PANCAKE: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.HONEY_CAKE_DISH: "res://assets/dishes/cake/D_CAKE_HONEY_CAKE.tscn",
	Item.HOT_HONEY_CAKE: "res://assets/dishes/cake/D_CAKE_HONEY_CAKE.tscn",
	Item.RAW_HONEY_CAKE: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.COCOA_CAKE_DISH: "res://assets/dishes/cake/D_CAKE_CHOCOLATE_CAKE.tscn",
	Item.HOT_COCOA_CAKE: "res://assets/dishes/cake/D_CAKE_CHOCOLATE_CAKE.tscn",
	Item.RAW_COCOA_CAKE: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.CARROT_CAKE_DISH: "res://assets/dishes/cake/D_CAKE_CARROT_CAKE.tscn",
	Item.HOT_CARROT_CAKE: "res://assets/dishes/cake/D_CAKE_CARROT_CAKE.tscn",
	Item.RAW_CARROT_CAKE: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.BEEF_DUMPLINGS_DISH: "res://assets/dishes/steam/D_STEAM_BEEF_DUMPLINGS.tscn",
	Item.HOT_BEEF_DUMPLINGS: "res://assets/dishes/steam/D_STEAM_BEEF_DUMPLINGS.tscn",
	Item.RAW_BEEF_DUMPLINGS: "res://assets/ingredients/dough/F_DOUGH_DOUGH_CUT.glb",
	Item.CARROT_DUMPLINGS_DISH: "res://assets/dishes/steam/D_STEAM_CARROT_DUMPLINGS.tscn",
	Item.HOT_CARROT_DUMPLINGS: "res://assets/dishes/steam/D_STEAM_CARROT_DUMPLINGS.tscn",
	Item.RAW_CARROT_DUMPLINGS: "res://assets/ingredients/sweep/F_SWEEP_CARROT_CUT.glb",
	Item.STEAMED_FISH_DISH: "res://assets/dishes/steam/D_STEAM_STEAMED_FISH.glb",
	Item.HOT_STEAMED_FISH: "res://assets/dishes/steam/D_STEAM_STEAMED_FISH.glb",
	Item.RAW_STEAMED_FISH: "res://assets/ingredients/sweep/F_SWEEP_CARROT_CUT.glb",
	Item.SHRIMP_DUMPLINGS_DISH: "res://assets/dishes/steam/D_STEAM_SHRIMP_DUMPLINGS.tscn",
	Item.HOT_SHRIMP_DUMPLINGS: "res://assets/dishes/steam/D_STEAM_SHRIMP_DUMPLINGS.tscn",
	Item.RAW_SHRIMP_DUMPLINGS: "res://assets/ingredients/sweep/F_SWEEP_CARROT_CUT.glb",
	Item.BOWL: "res://assets/equipment/containers/K_BOWL.glb",
	Item.TOMATO: "res://assets/ingredients/bulb/F_BULB_TOMATO_RAW.glb",
	Item.LETTUCE: "res://assets/ingredients/leaf/F_LEAF_LETTUCE_RAW.glb",
	Item.POTATO: "res://assets/ingredients/bulb/F_BULB_POTATO_RAW.glb",
	Item.CHICKEN: "res://assets/ingredients/chunk/F_CHUNK_CHICKEN_RAW.glb",
	Item.BEEF: "res://assets/ingredients/chunk/F_CHUNK_BEEF_RAW.glb",
	Item.PASTA: "res://assets/ingredients/dough/F_DOUGH_PASTA_RAW.glb",
	Item.WRAP: "res://assets/ingredients/sheet/F_SHEET_FAJITA_RAW.glb",
	Item.CUT_TOMATO: "res://assets/ingredients/bulb/F_BULB_TOMATO_CUT.glb",
	Item.CUT_LETTUCE: "res://assets/ingredients/leaf/F_LEAF_LETTUCE_CUT.glb",
	Item.CUT_POTATO: "res://assets/ingredients/bulb/F_BULB_POTATO_CUT.glb",
	Item.CUT_CHICKEN: "res://assets/ingredients/chunk/F_CHUNK_CHICKEN_CUT.glb",
	Item.CUT_BEEF: "res://assets/ingredients/chunk/F_CHUNK_BEEF_CUT.glb",
	Item.PASTA_READY: "res://assets/ingredients/dough/F_DOUGH_PASTA_COOK.glb",
	Item.HOT_TOMATO: "res://assets/ingredients/bulb/F_BULB_TOMATO_COOK.glb",
	Item.HOT_BEEF: "res://assets/ingredients/chunk/F_CHUNK_BEEF_COOK.tscn",
	Item.HOT_FISH: "res://assets/ingredients/sweep/F_SWEEP_FISH_COOK.tscn",
	Item.HOT_SHRIMP: "res://assets/ingredients/sweep/F_SWEEP_SHRIMP_COOK.tscn",
	Item.HOT_MUSHROOM: "res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_COOK.tscn",
	Item.HOT_CHICKEN: "res://assets/ingredients/chunk/F_CHUNK_CHICKEN_COOK.glb",
	Item.HOT_POTATO: "res://assets/ingredients/bulb/F_BULB_POTATO_COOK.glb",
	Item.TOMATO_PASTA_DISH: "res://assets/dishes/pasta/D_PASTA_TOMATO_PASTA.tscn",
	Item.SALAD_DISH: "res://assets/dishes/salad/D_SALAD_LETTUCE_SALAD.tscn",
	Item.TOMATO_SALAD_DISH: "res://assets/dishes/salad/D_SALAD_LETTUCE_TOMATO_SALAD.tscn",
	Item.GARDEN_SALAD_DISH: "res://assets/dishes/salad/D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD.tscn",
	Item.FRIES_DISH: "res://assets/dishes/fried/D_FRIED_FRIES.tscn",
	Item.NUGGETS_DISH: "res://assets/dishes/fried/D_FRIED_NUGGETS.tscn",
	Item.COMBO_DISH: "res://assets/dishes/fried/D_FRIED_NUGGETS_FRIES.tscn",
	Item.BEEF_PASTA_DISH: "res://assets/dishes/pasta/D_PASTA_BEEF_PASTA.tscn",
	Item.SEAFOOD_PASTA_DISH: "res://assets/dishes/pasta/D_PASTA_SEAFOOD_PASTA.tscn",
	Item.MUSHROOM_PASTA_DISH: "res://assets/dishes/pasta/D_PASTA_MUSHROOM_PASTA.tscn",
	Item.BEEF_WRAP_DISH: "res://assets/dishes/burrito/D_BURRITO_BEEF_BURRITO.tscn",
	Item.MUSHROOM_WRAP_DISH: "res://assets/dishes/burrito/D_BURRITO_MUSHROOM_BURRITO.tscn",

	Item.FISH: "res://assets/ingredients/sweep/F_SWEEP_FISH_RAW.glb",
	Item.CUT_FISH: "res://assets/ingredients/sweep/F_SWEEP_FISH_CUT.glb",
	Item.SHRIMP: "res://assets/ingredients/sweep/F_SWEEP_SHRIMP_RAW.glb",
	Item.CUT_SHRIMP: "res://assets/ingredients/sweep/F_SWEEP_SHRIMP_CUT.glb",
	Item.CUCUMBER: "res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_RAW.glb",
	Item.CUT_CUCUMBER: "res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_CUT.glb",
	Item.RICE: "res://assets/ingredients/grain/F_GRAIN_RICE_RAW.glb",
	Item.NORI: "res://assets/ingredients/sheet/F_SHEET_NORI_SEAWEED_RAW.glb",
	Item.POT: "res://assets/equipment/utensils/K_POT.glb",
	Item.POT_READY: "res://assets/ingredients/grain/F_GRAIN_RICE_COOK.glb",
	Item.FISH_PLATE: "res://assets/dishes/sushi/D_SUSHI_FISH_SASHIMI.tscn",
	Item.SHRIMP_PLATE: "res://assets/dishes/sushi/D_SUSHI_SHRIMP_SASHIMI.glb",
	Item.FISH_ROLL: "res://assets/dishes/sushi/D_SUSHI_FISH_SUSHI.tscn",
	Item.CUCUMBER_ROLL: "res://assets/dishes/sushi/D_SUSHI_CUCUMBER_SUSHI.tscn",
	Item.PEPPER: "res://assets/original/WC_PEPPER_RAW.glb",
	Item.CUT_PEPPER: "res://assets/original/WC_PEPPER_CUT.glb",
	Item.ROAST_PEPPER: "res://assets/original/WC_PEPPER_COOK.glb",
	Item.BURNT: "res://assets/original/WC_PEPPER_BURN.tscn",
	Item.MUSHROOM: "res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_RAW.glb",
	Item.CUT_MUSHROOM: "res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_CUT.glb",
	Item.ROAST_MUSHROOM: "res://assets/ingredients/compound/F_COMPOUND_MUSHROOM_COOK.tscn",
	-1: "res://assets/dishes/pizza/WC_PIZZA.glb",
}

# Scene references belong to live kitchens, not the global script.
static var FOOD: Dictionary = {}
static var _scopes: Dictionary = {}
static var _fallback: Array[int] = []
static var _queue: Array[int] = []
static var _pending := -2
static var _tree: SceneTree
static var _handoff := 0
static var misses := 0
static var misses_by_id: Dictionary = {}

static func _scoped(id: int) -> bool:
	for wanted in _scopes.values():
		if id in wanted:
			return true
	return false

static func food_scene(id: int) -> PackedScene:
	if id in FOOD:
		return FOOD[id]
	if not _scoped(id):
		misses += 1
		misses_by_id[id] = misses_by_id.get(id, 0) + 1
		_fallback.erase(id)
		_fallback.append(id)
		while _fallback.size() > 10:
			FOOD.erase(_fallback.pop_front())
	var path: String = FOOD_PATHS[id]
	var scene: PackedScene
	if _pending != -2 and FOOD_PATHS[_pending] == path:
		scene = ResourceLoader.load_threaded_get(path)
		_pending = -2
	else:
		scene = load(path)
	FOOD[id] = scene
	return scene

static func _prune() -> void:
	for id in FOOD.keys():
		if not _scoped(id) and id not in _fallback:
			FOOD.erase(id)

static func begin_food_scope(scope: int, wanted: Dictionary) -> void:
	_scopes[scope] = wanted
	for id in wanted:
		_fallback.erase(id)
		food_scene(id)
	_handoff = 0
	_prune()

static func _connect(tree: SceneTree) -> void:
	_tree = tree
	if not tree.process_frame.is_connected(_warm_step):
		tree.process_frame.connect(_warm_step)

static func end_food_scope(scope: int, preview: bool, tree: SceneTree) -> void:
	_scopes.erase(scope)
	if _scopes.is_empty():
		_queue.clear()
		_fallback.clear()
		if preview and is_instance_valid(tree):
			_handoff = Time.get_ticks_msec()+350
			_connect(tree)
		else:
			_handoff = 0
			FOOD.clear()
	else:
		_prune()

static func warm_preview(scope: int, wanted: Dictionary, tree: SceneTree) -> void:
	_scopes[scope] = wanted
	for id in wanted:
		if not id in FOOD and not id in _queue and id != _pending:
			_queue.append(id)
	_connect(tree)

static func _warm_step() -> void:
	if _pending != -2:
		var path: String = FOOD_PATHS[_pending]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if scene and (_scoped(_pending) or Time.get_ticks_msec() < _handoff):
			FOOD[_pending] = scene
		_pending = -2
	while not _queue.is_empty():
		var id: int = _queue.pop_front()
		if id in FOOD or not _scoped(id):
			continue
		if ResourceLoader.load_threaded_request(FOOD_PATHS[id], "PackedScene") == OK:
			_pending = id
		return
	if _handoff > Time.get_ticks_msec():
		return
	if _scopes.is_empty():
		FOOD.clear()
	_handoff = 0
	if is_instance_valid(_tree) and _tree.process_frame.is_connected(_warm_step):
		_tree.process_frame.disconnect(_warm_step)

static func visual_plan(stocks: Array[int], rules: State.Rules, preview: bool) -> Dictionary:
	var all: Dictionary = {}
	for item in stocks:
		all[item] = true
	if Item.DOUGH in all:
		all[-1] = true
	if preview:
		for item in [Item.POT, Item.BOWL, Item.BURNT]:
			all[item] = true
	else:
		var mask := 0
		for recipe in rules.recipes:
			mask |= recipe.components
		for row in [State.PLATE_MASK, State.PLATE_PARTS]:
			for id in row:
				if int(row[id]) != 0 and (int(row[id]) & mask) == int(row[id]):
					all[id] = true
		for item in [Item.POT, Item.BOWL, Item.BURNT]:
			all[item] = true
		for pass_i in 6:
			for row in [State.RINSE_MAP, State.PAN_FOOD, State.FRYING, State.FRY_FOOD, State.COOKED]:
				for id in row:
					if id in all or row[id] in all:
						all[id] = true
						all[row[id]] = true
			for i in State.CHOPPABLE.size():
				if State.CHOPPABLE[i] in all or State.CHOPPED[i] in all:
					all[State.CHOPPABLE[i]] = true
					all[State.CHOPPED[i]] = true
			for i in State.ROASTABLE.size():
				if State.ROASTABLE[i] in all or State.DISHES[i] in all:
					all[State.ROASTABLE[i]] = true
					all[State.DISHES[i]] = true
			if Item.RICE in all or Item.POT_READY in all:
				all[Item.RICE] = true
				all[Item.POT_READY] = true
			if Item.PASTA in all or Item.PASTA_READY in all:
				all[Item.PASTA] = true
				all[Item.PASTA_READY] = true
		if Item.DOUGH in all or Item.CUT_DOUGH in all:
			all[-1] = true
	# Bakery-only paths scoped by active menus; never preload a dormant chapter.
	var bakery_mask := 0
	for recipe in rules.recipes:
		bakery_mask |= recipe.components
	var bakery_recipes := [State.Recipe.MANTOU, State.Recipe.PORK_BAO, State.Recipe.GREEN_BAO, State.Recipe.BEEF_CARROT_BAO, State.Recipe.SHRIMP_BAO, State.Recipe.SCALLION_ROLL]
	for i in bakery_recipes.size():
		if bakery_mask & int(bakery_recipes[i]):
			for id in [Item.BAO_KNEADED, Item.BAO_PROOFED, Item.BAO_BURNT, State.BAO_RAW[i], State.BAO_HOT[i], State.PLATE_MASK.find_key(bakery_recipes[i])]:
				all[id] = true
			if i > 0:
				all[Item.BAO_WRAPPER] = true
			if i == 2:
				all[Item.GREEN_FILL_UNMIXED] = true
				all[Item.GREEN_FILL] = true
			elif i == 3:
				all[Item.BEEF_FILL_UNMIXED] = true
				all[Item.BEEF_FILL] = true
	var wanted := {}
	for id in all:
		if id in FOOD_PATHS:
			wanted[id] = true
	return wanted

# Stock is fitted to the crate separately. Keep these factors local to loose food.
const PORTION_SCALE := {
	Item.DIRTY_FISH: 3.35, Item.DIRTY_SHRIMP: 3.38,
	Item.LOBSTER_RAW: 2.3, Item.CLAM_RAW: 3.25, Item.DIRTY_LOBSTER: 2.3, Item.DIRTY_CRAB: 2.65, Item.DIRTY_CLAM: 3.25,
	Item.CRAB: 2.65, Item.CUT_CRAB: 2.85,
	Item.FISH: 4.05, Item.SHRIMP: 3.48, Item.CUCUMBER: 3.1, Item.PASTA: 4.12,
	Item.BEEF: 3.2, Item.CHICKEN: 3.25, Item.MUSHROOM: 5.55, Item.RICE: 4.4, Item.WRAP: 3.8,
	Item.POTATO: 3.8, Item.CUT_POTATO: 3.9, Item.HOT_POTATO: 3.35,
	Item.TOMATO: 3.75, Item.CUT_TOMATO: 3.55, Item.LETTUCE: 3.55,
	Item.PEPPER: 3.9, Item.CUT_PEPPER: 4.15, Item.ROAST_PEPPER: 4.15,
}

@export var carried := false

var models: Dictionary[State.Item, PackedScene] = {}

# Optional shared storage for single portions moving between conveyor cells.
var portion_bins: Dictionary[State.Item, Node3D] = {}
var _displayed := Item.EMPTY
var _count := 0
var oven := false
const PIZZA_ID := -1
const BAKED := {Item.HOT_PIZZA: 7, Item.HOT_SALAMI_PIZZA: 15, Item.HOT_CHICKEN_PIZZA: 23,
	Item.PIZZA_DISH: 7, Item.SALAMI_PIZZA_DISH: 15, Item.CHICKEN_PIZZA_DISH: 23}


func _pizza(item: State.Item) -> void:
	var plated := item in State.PLATE_ITEMS
	if plated:
		_place(PLATE, 2.55, Vector3.ZERO)
	var model := _place(food_scene(PIZZA_ID), 1.75 if oven else (1.9 if plated else 2.2), Vector3.UP * (.054 if plated else .018))
	var baked := item in BAKED
	var mask: int = BAKED.get(item, State.TRAYS.get(item, 0))
	model.get_node("Ball").visible = item == Item.DOUGH
	model.get_node("Tray").visible = not plated and item not in [Item.DOUGH, Item.CUT_DOUGH]
	model.get_node("Crust").visible = not baked and (bool(mask & 1) or item == Item.CUT_DOUGH)
	model.get_node("Golden").visible = baked
	model.get_node("Tomato").visible = bool(mask & 2)
	model.get_node("Cheese").visible = not baked and bool(mask & 4)
	model.get_node("Baked").visible = baked
	model.get_node("Sausage").visible = bool(mask & 8)
	model.get_node("Chicken").visible = bool(mask & 16)
	model.get_node("Char").visible = item == Item.BURNT_TRAY


func show_item(item: State.Item, count := 1) -> void:
	if item == _displayed and _count == count:
		return
	if _count > 0 and _displayed in portion_bins:
		get_child(0).reparent(portion_bins[_displayed], false)
	var was_boiling := _displayed in State.BOILING
	_displayed = item
	_count = count
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item in [Item.DOUGH, Item.CUT_DOUGH] or item in BAKED or State.on_tray(item) or item == Item.BURNT_TRAY:
		_pizza(item)
		return
	if item == Item.EMPTY or count == 0:
		return
	if item in portion_bins:
		var bin := portion_bins[item]
		if bin.get_child_count():
			bin.get_child(0).reparent(self, false)
		else:
			var portion := new()
			add_child(portion)
			portion.models = models
			portion.show_item(item)
		return
	if models.get(item) != null:
		add_child(models[item].instantiate())
	elif item == Item.NORI:
		for i in 3:
			_place(food_scene(item), 3.85, Vector3(0, i * 0.022, i * 0.035), (i - 1) * 0.13)
	elif item in State.CONTENTS or item in State.MIX.values():
		var base: int = State.MIX.find_key(item) if item in State.MIX.values() else item
		var mask: int = State.CONTENTS[base]
		_place(food_scene(Item.BOWL), 2.7, Vector3.ZERO)
		var index := 0
		for ingredient in State.INPUTS:
			if ingredient != Item.CUT_DOUGH and mask & State.INPUTS[ingredient]:
				_place(food_scene(ingredient), 1.5, Vector3(0.11, 0.14, 0).rotated(Vector3.UP, index * 2.1))
				index += 1
	elif item in State.SKILLETS:
		_place(SKILLET, 1.88, Vector3.ZERO, 0.73)
		if item != Item.SKILLET:
			var food := item
			if item in State.FRYING:
				food = State.PAN_FOOD.find_key(item)
			elif item == Item.PAN_BURNT:
				food = Item.BURNT
			_place(food_scene(food), 3.25, Vector3.UP * 0.06)
	elif item == Item.NORI_RICE:
		_place(food_scene(Item.NORI), 3.25, Vector3.ZERO)
		_place(food_scene(Item.POT_READY), 2.9, Vector3.UP * 0.05)
	elif item in State.POTS:
		_show_pot(item, was_boiling)
	elif item == Item.DIRTY_PLATES:
		_place(DIRTY, 2.55, Vector3.ZERO)
	elif (item in State.PLATE_ITEMS and item in FOOD_PATHS) or item in State.COOKED.values():
		var serving := _place(food_scene(item), 2.55, Vector3.ZERO)
		if item >= Item.BUN:
			var reusable_content := serving.find_child("ReusableFoodContent", true, false) as Node3D
			if reusable_content != null:
				# Scale the complete native food assembly as one piece, just as
				# the previous baked content mesh; retain original relative poses.
				var box := global_transform.affine_inverse() * reusable_content.global_transform * model_bounds(reusable_content)
				var ratio := 0.57 / maxf(box.size.x, box.size.z)
				reusable_content.scale *= Vector3(ratio, 1, ratio)
			else:
				for mesh in serving.find_children("*_content", "MeshInstance3D", true, false):
					var box: AABB = global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
					var ratio := 0.57 / maxf(box.size.x, box.size.z)
					mesh.scale *= Vector3(ratio, 1, ratio)
			if item in State.COOKED.values():
				var dish := serving.find_child("Porcelain", true, false)
				if dish:
					dish.hide()
	elif item in State.PLATE_ITEMS:
		_place(PLATE, 2.55, Vector3.ZERO)
		if item >= Item.CUCUMBER_PLATE:
			_show_partial_plate(item)
		elif item == Item.PLATED_DUO:
			_place(food_scene(Item.ROAST_PEPPER), 2.04, Vector3(-0.121, 0.052, 0))
			_place(food_scene(Item.ROAST_MUSHROOM), 1.95, Vector3(0.148, 0.052, 0))
		elif item != Item.PLATE:
			_place(food_scene(Item.ROAST_PEPPER if item == Item.PLATED_PEPPER else Item.ROAST_MUSHROOM),
					4.15 if item == Item.PLATED_PEPPER else 3.25, Vector3.UP * 0.052)
	else:
		var portion := _place(food_scene(item), PORTION_SCALE.get(item, 3.25), Vector3.ZERO)
		if item == Item.PASTA:
			portion.scale.z *= 1.65
		elif item == Item.WRAP:
			portion.scale.y *= 0.25
	# Raise the whole top serving, including toppings, above the nested stack.
	if count > 1:
		const STEP := 0.074
		for part in get_children():
			part.position.y += (count - 1) * STEP
		for index in count - 1:
			_place(DIRTY if item == Item.DIRTY_PLATES else PLATE, 2.55, Vector3.UP * (index * STEP))


func _show_partial_plate(item: State.Item) -> void:
	var parts: Array[int] = []
	for id in State.PLATE_PARTS:
		if id != Item.NORI_RICE and State.PLATE_MASK[item] & State.PLATE_PARTS[id]:
			parts.append(id)
	# Spread toppings sideways so the first ingredient remains visible.
	for id in parts:
		var side := 0.0 if parts.size() == 1 else (-1.0 if id == parts[0] else 1.0)
		var model := _place(food_scene(id), 3.25, Vector3(side * 0.136, 0.064, 0))
		if side != 0:
			model.scale *= Vector3(0.58, 0.8, 0.85)
		if id == Item.WRAP:
			model.scale.y *= 0.25


func _show_pot(item: State.Item, was_boiling: bool) -> void:
	# The GLB hinge is on +Z. Open sideways in hand to clear the chef.
	var pot := _place(food_scene(Item.POT), 1.65, Vector3.ZERO, PI / 2 if carried else PI)
	var lid := pot.find_child("K_POT_lid", true, false) as Node3D
	if item in State.BOILING:
		return
	if item == Item.POT:
		lid.hide()
		return
	if was_boiling:
		lid.create_tween().tween_property(lid, "rotation:x", 1.85, 0.22).set_trans(Tween.TRANS_SINE)
	else:
		lid.rotation.x = 1.85
	var filling_position := Vector3.UP * (0.207 * pot.scale.y)
	if item == Item.PASTA_READY:
		_place(food_scene(item), 3.35, filling_position)
	elif item in State.BURNT:
		_place(food_scene(Item.BURNT), 3.9, filling_position)
	else:
		_place(food_scene(item), 4.1, filling_position)


func _place(scene: PackedScene, factor: float, at: Vector3, yaw := 0.0) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	add_child(model)
	if model.has_method("set_carried"):
		model.call("set_carried",carried)
	return model


# Normalize by the visible mesh, including nested GLB transforms and pivots.
func show_stock(item: State.Item) -> void:
	if _displayed == item:
		return
	_displayed = item
	if item in [Item.BUN, Item.CHEESE]:
		_place(food_scene(item), 4.65, Vector3.UP * 0.02, -0.18)
		return
	if item == Item.RICE:
		# A single heaped bowl matches the turquoise rice icon.
		var bowl := _place(preload("res://assets/equipment/containers/K_BOWL.glb"), 4.25, Vector3.UP * 0.022)
		bowl.scale.y = 2.7
		var glaze := StandardMaterial3D.new()
		glaze.albedo_color = Color("447c7d")
		glaze.roughness = 0.32
		for part in bowl.find_children("*", "MeshInstance3D", true, false):
			part.material_override = glaze
		var rim := TorusMesh.new()
		rim.inner_radius = 0.418
		rim.outer_radius = 0.47
		rim.rings = 32
		rim.ring_segments = 8
		var lip := MeshInstance3D.new()
		lip.mesh = rim
		var ceramic := StandardMaterial3D.new()
		ceramic.albedo_color = Color("e6d7ba")
		lip.material_override = ceramic
		lip.position.y = 0.263
		add_child(lip)
		_place(food_scene(item), 5.58, Vector3.UP * 0.212)
		return
	if item == Item.NORI:
		# Stagger the glossy sheets so the three dark edges stay distinct.
		for i in 3:
			var sheet := _place(food_scene(item), 4.05, Vector3(0.077 * (i - 1), 0.086 + i * 0.044, (1 - i) * 0.086), (i - 1) * 0.19)
			sheet.rotation.x = 0.155
		return
	# A single curled prawn fills the ice bed. Two opposing cuts fill a butcher tray.
	if item == Item.CRAB:
		_place(food_scene(item), 3.75, Vector3.UP * 0.035)
		return
	if item == Item.SHRIMP:
		_place(food_scene(item), 4.95, Vector3.UP * 0.035)
		return
	if item in [Item.CHICKEN, Item.BEEF]:
		for side in [-1, 1]:
			var cut := _place(food_scene(item), 4.02, Vector3(0, 0.04, side * 0.213), PI if side > 0 else 0.0)
			cut.scale.z *= 0.82
		return
	if item == Item.WRAP:
		for i in 3:
			var flatbread := _place(food_scene(item), 5.52, Vector3.UP * (0.02 + i * 0.084), i * 0.16)
			flatbread.scale.y *= 0.18
		return
	if item == Item.CUCUMBER:
		# Opposite stems, with enough space to read each silhouette.
		for side in [-1, 1]:
			var cucumber := _place(food_scene(item), 4.3, Vector3(0, 0.03, side * 0.173), PI if side < 0 else 0.0)
			cucumber.rotation.y += 0.13
		return
	var long_food := item in [Item.FISH, Item.PASTA]
	var columns := 3 if item in [Item.POTATO, Item.TOMATO] else 2
	var rows := 3 if long_food else 2
	if long_food:
		columns = 1
	var sample: Node3D = food_scene(item).instantiate()
	add_child(sample)
	var bounds := model_bounds(sample)
	var yaw := PI / 2 if long_food and bounds.size.z > bounds.size.x else 0.0
	var oriented := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * bounds
	var depth := 1.0 / rows
	var factor := minf(0.96 / columns / maxf(oriented.size.x, 0.01), depth / maxf(oriented.size.z, 0.01))
	factor = minf(factor, 0.42 / maxf(oriented.size.y, 0.01))
	for i in rows * columns:
		var model: Node3D = sample if i == 0 else food_scene(item).instantiate()
		if i > 0:
			add_child(model)
		var x := (float(i % columns) + 0.5) / columns - 0.5
		var z := (floorf(float(i) / columns) + 0.5) / rows - 0.5
		model.rotation.y = yaw + (i - 1) * 0.075
		model.scale = Vector3.ONE * factor
		model.position = Vector3(x, 0.02 + oriented.size.y * factor * 0.5, z) - model.basis * bounds.get_center()


static func model_bounds(sample: Node3D) -> AABB:
	var bounds := AABB()
	var local := sample.global_transform.affine_inverse()
	for mesh in sample.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = local * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	return bounds
