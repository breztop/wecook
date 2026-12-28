extends RefCounted

## Asset paths and visual metadata only; no instances, cache, or game state.
## New dishes add entries here; KitchenItemView preserves its public constants.
const State := preload("res://kitchen/rules/kitchen_food_catalog.gd")
const Item := State.Item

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

const PIZZA_ID := -1

const BAKED := {Item.HOT_PIZZA: 7, Item.HOT_SALAMI_PIZZA: 15, Item.HOT_CHICKEN_PIZZA: 23,
	Item.PIZZA_DISH: 7, Item.SALAMI_PIZZA_DISH: 15, Item.CHICKEN_PIZZA_DISH: 23}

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
	# The preview displays stocks only; the existing threaded match warm-up
	# loads the full bakery menu after the first preview frame.
	if not preview:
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
