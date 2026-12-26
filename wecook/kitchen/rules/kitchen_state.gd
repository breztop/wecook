extends RefCounted

const Rules := preload("res://kitchen/rules/kitchen_level.gd")
const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")

enum Phase { READY, RUNNING, FINISHED }
enum Kind { CRATE, PREP, STOVE, HATCH, COUNTER, TRASH, PLATES, SINK, RANGE, PAN, FRYER, DRAIN, RETURNS, MIXER, OVEN, GRIDDLE, STEAM, PIZZA_TRAY, CATCH, RINSE, SOUP, SEAFOOD_GRILL, BAO_MIX, BAO_PROOF, BAO_ROLL, BAO_FORM, BAO_CRIMP }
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
	BUN,
	CHEESE,
	CUT_CHEESE,
	DOUGH,
	CUT_DOUGH,
	SAUSAGE,
	CUT_SAUSAGE,
	FLOUR,
	EGG,
	HONEY,
	CUT_HONEY,
	CARROT,
	CUT_CARROT,
	CHOCOLATE,
	CUT_CHOCOLATE,
	PAN_CHICKEN,
	SEARED_CHICKEN,
	CHICKEN_WRAP_DISH,
	BURGER_DISH,
	CHEESEBURGER_DISH,
	GREEN_BURGER_DISH,
	GARDEN_BURGER_DISH,
	DELUXE_ROLL_DISH,
	PIZZA_DISH,
	HOT_PIZZA,
	RAW_PIZZA,
	SALAMI_PIZZA_DISH,
	HOT_SALAMI_PIZZA,
	RAW_SALAMI_PIZZA,
	CHICKEN_PIZZA_DISH,
	HOT_CHICKEN_PIZZA,
	RAW_CHICKEN_PIZZA,
	PANCAKE_DISH,
	HOT_PANCAKE,
	RAW_PANCAKE,
	COCOA_PANCAKE_DISH,
	HOT_COCOA_PANCAKE,
	RAW_COCOA_PANCAKE,
	HONEY_CAKE_DISH,
	HOT_HONEY_CAKE,
	RAW_HONEY_CAKE,
	COCOA_CAKE_DISH,
	HOT_COCOA_CAKE,
	RAW_COCOA_CAKE,
	CARROT_CAKE_DISH,
	HOT_CARROT_CAKE,
	RAW_CARROT_CAKE,
	BEEF_DUMPLINGS_DISH,
	HOT_BEEF_DUMPLINGS,
	RAW_BEEF_DUMPLINGS,
	CARROT_DUMPLINGS_DISH,
	HOT_CARROT_DUMPLINGS,
	RAW_CARROT_DUMPLINGS,
	STEAMED_FISH_DISH,
	HOT_STEAMED_FISH,
	RAW_STEAMED_FISH,
	SHRIMP_DUMPLINGS_DISH,
	HOT_SHRIMP_DUMPLINGS,
	RAW_SHRIMP_DUMPLINGS,
	PLATE_393216,
	PLATE_262176,
	PLATE_262144,
	PLATE_524288,
	PLATE_1572864,
	PLATE_1056768,
	PLATE_1048576,
	PLATE_1573376,
	PLATE_1057280,
	PLATE_1049088,
	PLATE_532992,
	PLATE_524800,
	PLATE_8704,
	PLATE_533504,
	PLATE_525824,
	PLATE_525312,
	PLATE_9728,
	PLATE_9216,
	PLATE_84,
	PLATE_52,
	PLATE_20,
	BOWL,
	BASE_7,
	BASE_5,
	BASE_3,
	BASE_15,
	BASE_13,
	BASE_11,
	BASE_9,
	BASE_23,
	BASE_21,
	BASE_19,
	BASE_17,
	BASE_96,
	BASE_64,
	BASE_32,
	BASE_352,
	BASE_320,
	BASE_288,
	BASE_256,
	BASE_224,
	BASE_192,
	BASE_160,
	BASE_128,
	BASE_480,
	BASE_448,
	BASE_416,
	BASE_384,
	BASE_736,
	BASE_704,
	BASE_672,
	BASE_640,
	BASE_608,
	BASE_576,
	BASE_544,
	BASE_512,
	BASE_1056,
	BASE_1024,
	BASE_2080,
	BASE_2048,
	TRAY_DOUGH,
	BURNT_TRAY,
	TRAY_0,
	TRAY_2,
	TRAY_4,
	TRAY_6,
	TRAY_8,
	TRAY_10,
	TRAY_12,
	TRAY_14,
	TRAY_16,
	TRAY_18,
	TRAY_20,
	TRAY_22,
	CRAB,
	CUT_CRAB,
	HOT_STEAMED_CRAB,
	STEAMED_CRAB_DISH,
	LOBSTER_RAW,
	CLAM_RAW,
	DIRTY_LOBSTER,
	DIRTY_CRAB,
	DIRTY_CLAM,
	SHRIMP_SUSHI_DISH,
	SQUID_RAW,
	CUT_SQUID,
	SCALLOP_RAW,
	HOT_STEAMED_LOBSTER,
	STEAMED_LOBSTER_DISH,
	HOT_CLAM_SOUP,
	CLAM_SOUP_DISH,
	HOT_GARLIC_SCALLOPS,
	GARLIC_SCALLOPS_DISH,
	HOT_GRILLED_SQUID,
	GRILLED_SQUID_DISH,
	DIRTY_FISH,
	DIRTY_SHRIMP,
	PORK,
	CUT_PORK,
	BOK_CHOY,
	CUT_BOK_CHOY,
	SPRING_ONION,
	CUT_SPRING_ONION,
	BAO_KNEADED,
	BAO_PROOFED,
	BAO_WRAPPER,
	GREEN_FILL_UNMIXED,
	GREEN_FILL,
	BEEF_FILL_UNMIXED,
	BEEF_FILL,
	RAW_MANTOU,
	HOT_MANTOU,
	MANTOU_DISH,
	RAW_PORK_BAO,
	HOT_PORK_BAO,
	PORK_BAO_DISH,
	RAW_GREEN_BAO,
	HOT_GREEN_BAO,
	GREEN_BAO_DISH,
	RAW_BEEF_CARROT_BAO,
	HOT_BEEF_CARROT_BAO,
	BEEF_CARROT_BAO_DISH,
	RAW_SHRIMP_BAO,
	HOT_SHRIMP_BAO,
	SHRIMP_BAO_DISH,
	RAW_SCALLION_ROLL,
	HOT_SCALLION_ROLL,
	SCALLION_ROLL_DISH,
	BAO_BURNT,
}

const RAW := [Item.BUN, Item.CHEESE, Item.DOUGH, Item.SAUSAGE, Item.FLOUR, Item.EGG, Item.HONEY, Item.CARROT, Item.CHOCOLATE, Item.PEPPER, Item.MUSHROOM, Item.FISH, Item.SHRIMP, Item.CUCUMBER, Item.RICE, Item.NORI, Item.TOMATO, Item.LETTUCE, Item.POTATO, Item.CHICKEN, Item.BEEF, Item.PASTA, Item.WRAP, Item.CRAB, Item.LOBSTER_RAW, Item.CLAM_RAW, Item.DIRTY_LOBSTER, Item.DIRTY_CRAB, Item.DIRTY_CLAM, Item.SQUID_RAW, Item.SCALLOP_RAW, Item.DIRTY_FISH, Item.DIRTY_SHRIMP, Item.PORK, Item.BOK_CHOY, Item.SPRING_ONION, Item.BAO_KNEADED, Item.BAO_PROOFED, Item.BAO_WRAPPER, Item.GREEN_FILL, Item.BEEF_FILL, Item.RAW_MANTOU, Item.RAW_PORK_BAO, Item.RAW_GREEN_BAO, Item.RAW_BEEF_CARROT_BAO, Item.RAW_SHRIMP_BAO, Item.RAW_SCALLION_ROLL]
const CHOPPED := [Item.CUT_CHEESE, Item.CUT_DOUGH, Item.CUT_SAUSAGE, Item.CUT_HONEY, Item.CUT_CARROT, Item.CUT_CHOCOLATE, Item.CUT_PEPPER, Item.CUT_MUSHROOM, Item.CUT_FISH, Item.CUT_SHRIMP, Item.CUT_CUCUMBER, Item.CUT_TOMATO, Item.CUT_LETTUCE, Item.CUT_POTATO, Item.CUT_CHICKEN, Item.CUT_BEEF, Item.CUT_CRAB, Item.CUT_SQUID, Item.CUT_PORK, Item.CUT_BOK_CHOY, Item.CUT_SPRING_ONION]
const POTS := [Item.POT, Item.POT_RAW, Item.POT_READY, Item.POT_BURNT, Item.PASTA_RAW, Item.PASTA_READY, Item.PASTA_BURNT]
const BURNT := [Item.BURNT, Item.PAN_BURNT, Item.POT_BURNT, Item.PASTA_BURNT, Item.BAO_BURNT]
const CHOPPABLE := [Item.CHEESE, Item.DOUGH, Item.SAUSAGE, Item.HONEY, Item.CARROT, Item.CHOCOLATE, Item.PEPPER, Item.MUSHROOM, Item.FISH, Item.SHRIMP, Item.CUCUMBER, Item.TOMATO, Item.LETTUCE, Item.POTATO, Item.CHICKEN, Item.BEEF, Item.CRAB, Item.SQUID_RAW, Item.PORK, Item.BOK_CHOY, Item.SPRING_ONION]
# Distinct live dirty stock; only rinse accepts it as processing input.
const RINSE_MAP := {Item.DIRTY_LOBSTER: Item.LOBSTER_RAW, Item.DIRTY_CRAB: Item.CRAB, Item.DIRTY_CLAM: Item.CLAM_RAW, Item.DIRTY_FISH: Item.FISH, Item.DIRTY_SHRIMP: Item.SHRIMP}
const RINSE_TIME := 2.8
const CATCH_RESPAWN := 3.0
const CATCH_STEP := 3.4
const CATCH_RADIUS := 0.35 # < one 1.18 m tile between any two positions.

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

const ROASTABLE := [Item.CUT_PEPPER, Item.CUT_MUSHROOM]
const DISHES := [Item.ROAST_PEPPER, Item.ROAST_MUSHROOM]
# Plate masks are recipe IDs, never enum offsets. A partial roll can be
# set down, exchanged between cooks, and completed in any order.
const PLATE_MASK := {
	Item.MANTOU_DISH: Recipe.MANTOU,
	Item.PORK_BAO_DISH: Recipe.PORK_BAO,
	Item.GREEN_BAO_DISH: Recipe.GREEN_BAO,
	Item.BEEF_CARROT_BAO_DISH: Recipe.BEEF_CARROT_BAO,
	Item.SHRIMP_BAO_DISH: Recipe.SHRIMP_BAO,
	Item.SCALLION_ROLL_DISH: Recipe.SCALLION_ROLL,

	Item.STEAMED_LOBSTER_DISH: Recipe.STEAMED_LOBSTER,
	Item.CLAM_SOUP_DISH: Recipe.CLAM_SOUP,
	Item.GARLIC_SCALLOPS_DISH: Recipe.GARLIC_SCALLOPS,
	Item.GRILLED_SQUID_DISH: Recipe.GRILLED_SQUID,
	Item.SHRIMP_SUSHI_DISH: Recipe.SHRIMP_SUSHI,
	Item.CHICKEN_WRAP_DISH: 393248,
	Item.BURGER_DISH: 532480,
	Item.CHEESEBURGER_DISH: 1581056,
	Item.GREEN_BURGER_DISH: 1581568,
	Item.GARDEN_BURGER_DISH: 534016,
	Item.DELUXE_ROLL_DISH: 116,
	Item.PIZZA_DISH: 2097152,
	Item.SALAMI_PIZZA_DISH: 4194304,
	Item.CHICKEN_PIZZA_DISH: 8388608,
	Item.PANCAKE_DISH: 16777216,
	Item.COCOA_PANCAKE_DISH: 33554432,
	Item.HONEY_CAKE_DISH: 67108864,
	Item.COCOA_CAKE_DISH: 134217728,
	Item.CARROT_CAKE_DISH: 268435456,
	Item.BEEF_DUMPLINGS_DISH: 536870912,
	Item.CARROT_DUMPLINGS_DISH: 1073741824,
	Item.STEAMED_FISH_DISH: 2147483648,
	Item.SHRIMP_DUMPLINGS_DISH: 4294967296,
	Item.STEAMED_CRAB_DISH: Recipe.STEAMED_CRAB,
	Item.PLATE_393216: 393216,
	Item.PLATE_262176: 262176,
	Item.PLATE_262144: 262144,
	Item.PLATE_524288: 524288,
	Item.PLATE_1572864: 1572864,
	Item.PLATE_1056768: 1056768,
	Item.PLATE_1048576: 1048576,
	Item.PLATE_1573376: 1573376,
	Item.PLATE_1057280: 1057280,
	Item.PLATE_1049088: 1049088,
	Item.PLATE_532992: 532992,
	Item.PLATE_524800: 524800,
	Item.PLATE_8704: 8704,
	Item.PLATE_533504: 533504,
	Item.PLATE_525824: 525824,
	Item.PLATE_525312: 525312,
	Item.PLATE_9728: 9728,
	Item.PLATE_9216: 9216,
	Item.PLATE_84: 84,
	Item.PLATE_52: 52,
	Item.PLATE_20: 20,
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
const PLATE_PARTS := {
	Item.HOT_MANTOU: Recipe.MANTOU,
	Item.HOT_PORK_BAO: Recipe.PORK_BAO,
	Item.HOT_GREEN_BAO: Recipe.GREEN_BAO,
	Item.HOT_BEEF_CARROT_BAO: Recipe.BEEF_CARROT_BAO,
	Item.HOT_SHRIMP_BAO: Recipe.SHRIMP_BAO,
	Item.HOT_SCALLION_ROLL: Recipe.SCALLION_ROLL,

	Item.HOT_STEAMED_LOBSTER: Recipe.STEAMED_LOBSTER,
	Item.HOT_CLAM_SOUP: Recipe.CLAM_SOUP,
	Item.HOT_GARLIC_SCALLOPS: Recipe.GARLIC_SCALLOPS,
	Item.HOT_GRILLED_SQUID: Recipe.GRILLED_SQUID,
	Item.SEARED_CHICKEN: 262144,
	Item.BUN: 524288,
	Item.CUT_CHEESE: 1048576,
	Item.HOT_PIZZA: 2097152,
	Item.HOT_SALAMI_PIZZA: 4194304,
	Item.HOT_CHICKEN_PIZZA: 8388608,
	Item.HOT_PANCAKE: 16777216,
	Item.HOT_COCOA_PANCAKE: 33554432,
	Item.HOT_HONEY_CAKE: 67108864,
	Item.HOT_COCOA_CAKE: 134217728,
	Item.HOT_CARROT_CAKE: 268435456,
	Item.HOT_BEEF_DUMPLINGS: 536870912,
	Item.HOT_CARROT_DUMPLINGS: 1073741824,
	Item.HOT_STEAMED_FISH: 2147483648,
	Item.HOT_STEAMED_CRAB: Recipe.STEAMED_CRAB,
	Item.HOT_SHRIMP_DUMPLINGS: 4294967296,Item.NORI_RICE: Recipe.RICE | Recipe.NORI, Item.CUT_FISH:Recipe.FISH, Item.CUT_SHRIMP:Recipe.SHRIMP, Item.CUT_CUCUMBER:Recipe.CUCUMBER, Item.NORI:Recipe.NORI, Item.POT_READY:Recipe.RICE, Item.CUT_LETTUCE: Recipe.LETTUCE, Item.CUT_TOMATO: Recipe.TOMATO, Item.PASTA_READY: Recipe.PASTA, Item.WRAP: Recipe.WRAP, Item.HOT_TOMATO: Recipe.SAUCE, Item.HOT_BEEF: Recipe.BEEF, Item.HOT_FISH: Recipe.SEARED_FISH, Item.HOT_SHRIMP: Recipe.SEARED_SHRIMP, Item.HOT_MUSHROOM: Recipe.SAUTEED_MUSHROOM, Item.HOT_CHICKEN: Recipe.NUGGETS, Item.HOT_POTATO: Recipe.FRIES}
const FULL_POTS := [Item.POT_READY, Item.PASTA_READY]
const BOILING := {Item.POT_RAW: Item.POT_READY, Item.PASTA_RAW: Item.PASTA_READY}
const PAN_FOOD := {Item.CUT_CHICKEN: Item.PAN_CHICKEN, Item.CUT_TOMATO: Item.PAN_TOMATO, Item.CUT_BEEF: Item.PAN_BEEF, Item.CUT_FISH: Item.PAN_FISH, Item.CUT_SHRIMP: Item.PAN_SHRIMP, Item.CUT_MUSHROOM: Item.PAN_MUSHROOM}
const FRYING := {Item.PAN_CHICKEN: Item.SEARED_CHICKEN, Item.PAN_TOMATO: Item.HOT_TOMATO, Item.PAN_BEEF: Item.HOT_BEEF, Item.PAN_FISH: Item.HOT_FISH, Item.PAN_SHRIMP: Item.HOT_SHRIMP, Item.PAN_MUSHROOM: Item.HOT_MUSHROOM}
const SKILLETS := [Item.PAN_CHICKEN, Item.SEARED_CHICKEN, Item.SKILLET, Item.PAN_BURNT, Item.PAN_TOMATO, Item.PAN_BEEF, Item.PAN_FISH, Item.PAN_SHRIMP, Item.PAN_MUSHROOM, Item.HOT_TOMATO, Item.HOT_BEEF, Item.HOT_FISH, Item.HOT_SHRIMP, Item.HOT_MUSHROOM]
const FRY_FOOD := {Item.CUT_CHICKEN: Item.HOT_CHICKEN, Item.CUT_POTATO: Item.HOT_POTATO}
const HOT := [Item.SEARED_CHICKEN, Item.HOT_TOMATO, Item.HOT_BEEF, Item.HOT_FISH, Item.HOT_SHRIMP, Item.HOT_MUSHROOM, Item.HOT_CHICKEN, Item.HOT_POTATO]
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
	"Bun",
	"Cheese",
	"Cut cheese",
	"Dough",
	"Cut dough",
	"Sausage",
	"Cut sausage",
	"Flour",
	"Egg",
	"Honey",
	"Cut honey",
	"Carrot",
	"Cut carrot",
	"Chocolate",
	"Cut chocolate",
	"Pan of chicken",
	"Seared chicken",
	"Chicken wrap",
	"Burger",
	"Cheeseburger",
	"Green burger",
	"Garden burger",
	"Deluxe roll",
	"Pizza",
	"Pizza",
	"Uncooked Pizza",
	"Salami pizza",
	"Salami pizza",
	"Uncooked Salami pizza",
	"Chicken pizza",
	"Chicken pizza",
	"Uncooked Chicken pizza",
	"Pancake",
	"Pancake",
	"Uncooked Pancake",
	"Cocoa pancake",
	"Cocoa pancake",
	"Uncooked Cocoa pancake",
	"Honey cake",
	"Honey cake",
	"Uncooked Honey cake",
	"Cocoa cake",
	"Cocoa cake",
	"Uncooked Cocoa cake",
	"Carrot cake",
	"Carrot cake",
	"Uncooked Carrot cake",
	"Beef dumplings",
	"Beef dumplings",
	"Uncooked Beef dumplings",
	"Carrot dumplings",
	"Carrot dumplings",
	"Uncooked Carrot dumplings",
	"Steamed fish",
	"Steamed fish",
	"Uncooked Steamed fish",
	"Shrimp dumplings",
	"Shrimp dumplings",
	"Uncooked Shrimp dumplings",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Partial plate",
	"Mixing bowl",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Pizza base",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Mixing bowl",
	"Pizza tray",
	"Burnt",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Pizza tray",
	"Crab",
	"Prepared crab",
	"Steamed crab",
	"Steamed crab",
	"Lobster",
	"Clam",
	"Dirty live lobster",
	"Dirty live crab",
	"Dirty live clam",
	"Shrimp sushi",
	"Squid",
	"Cut squid",
	"Scallop",
	"Steamed lobster",
	"Steamed lobster",
	"Clam soup",
	"Clam soup",
	"Garlic scallops",
	"Garlic scallops",
	"Grilled squid rings",
	"Grilled squid rings",
	"Dirty live fish",
	"Dirty live shrimp",
	"Pork",
	"Cut Pork",
	"Bok Choy",
	"Cut Bok Choy",
	"Spring Onion",
	"Cut Spring Onion",
	"Bao Kneaded",
	"Bao Proofed",
	"Bao Wrapper",
	"Green Fill Unmixed",
	"Green Fill",
	"Beef Fill Unmixed",
	"Beef Fill",
	"Raw Mantou",
	"Hot Mantou",
	"Mantou Dish",
	"Raw Pork Bao",
	"Hot Pork Bao",
	"Pork Bao Dish",
	"Raw Green Bao",
	"Hot Green Bao",
	"Green Bao Dish",
	"Raw Beef Carrot Bao",
	"Hot Beef Carrot Bao",
	"Beef Carrot Bao Dish",
	"Raw Shrimp Bao",
	"Hot Shrimp Bao",
	"Shrimp Bao Dish",
	"Raw Scallion Roll",
	"Hot Scallion Roll",
	"Scallion Roll Dish",
	"Bao Burnt",
]


const TRAYS := {
	Item.TRAY_0: 0,
	Item.TRAY_2: 2,
	Item.TRAY_4: 4,
	Item.TRAY_6: 6,
	Item.TRAY_8: 8,
	Item.TRAY_10: 10,
	Item.TRAY_12: 12,
	Item.TRAY_14: 14,
	Item.TRAY_16: 16,
	Item.TRAY_18: 18,
	Item.TRAY_20: 20,
	Item.TRAY_22: 22,

	Item.TRAY_DOUGH: 1,
	Item.BASE_7: 7,
	Item.BASE_5: 5,
	Item.BASE_3: 3,
	Item.BASE_15: 15,
	Item.BASE_13: 13,
	Item.BASE_11: 11,
	Item.BASE_9: 9,
	Item.BASE_23: 23,
	Item.BASE_21: 21,
	Item.BASE_19: 19,
	Item.BASE_17: 17,
}
const CONTENTS := {
	Item.BOWL: 0,
	Item.BASE_96: 96,
	Item.BASE_64: 64,
	Item.BASE_32: 32,
	Item.BASE_352: 352,
	Item.BASE_320: 320,
	Item.BASE_288: 288,
	Item.BASE_256: 256,
	Item.BASE_224: 224,
	Item.BASE_192: 192,
	Item.BASE_160: 160,
	Item.BASE_128: 128,
	Item.BASE_480: 480,
	Item.BASE_448: 448,
	Item.BASE_416: 416,
	Item.BASE_384: 384,
	Item.BASE_736: 736,
	Item.BASE_704: 704,
	Item.BASE_672: 672,
	Item.BASE_640: 640,
	Item.BASE_608: 608,
	Item.BASE_576: 576,
	Item.BASE_544: 544,
	Item.BASE_512: 512,
	Item.BASE_1056: 1056,
	Item.BASE_1024: 1024,
	Item.BASE_2080: 2080,
	Item.BASE_2048: 2048,
}
const INPUTS := {
	Item.CUT_DOUGH: 1,
	Item.CUT_TOMATO: 2,
	Item.CUT_CHEESE: 4,
	Item.CUT_SAUSAGE: 8,
	Item.CUT_CHICKEN: 16,
	Item.FLOUR: 32,
	Item.EGG: 64,
	Item.CUT_HONEY: 128,
	Item.CUT_CHOCOLATE: 256,
	Item.CUT_CARROT: 512,
	Item.CUT_BEEF: 1024,
	Item.CUT_SHRIMP: 2048,
}
const MIX := {
	Item.BASE_96: Item.RAW_PANCAKE,
	Item.BASE_352: Item.RAW_COCOA_PANCAKE,
	Item.BASE_224: Item.RAW_HONEY_CAKE,
	Item.BASE_480: Item.RAW_COCOA_CAKE,
	Item.BASE_736: Item.RAW_CARROT_CAKE,
	Item.BASE_1056: Item.RAW_BEEF_DUMPLINGS,
	Item.BASE_544: Item.RAW_CARROT_DUMPLINGS,
	Item.BASE_2080: Item.RAW_SHRIMP_DUMPLINGS,
}
const COOKED := {
	Item.RAW_MANTOU: Item.HOT_MANTOU,
	Item.RAW_PORK_BAO: Item.HOT_PORK_BAO,
	Item.RAW_GREEN_BAO: Item.HOT_GREEN_BAO,
	Item.RAW_BEEF_CARROT_BAO: Item.HOT_BEEF_CARROT_BAO,
	Item.RAW_SHRIMP_BAO: Item.HOT_SHRIMP_BAO,
	Item.RAW_SCALLION_ROLL: Item.HOT_SCALLION_ROLL,

	Item.LOBSTER_RAW: Item.HOT_STEAMED_LOBSTER,
	Item.CLAM_RAW: Item.HOT_CLAM_SOUP,
	Item.SCALLOP_RAW: Item.HOT_GARLIC_SCALLOPS,
	Item.CUT_SQUID: Item.HOT_GRILLED_SQUID,
	Item.BASE_7: Item.HOT_PIZZA,
	Item.BASE_15: Item.HOT_SALAMI_PIZZA,
	Item.BASE_23: Item.HOT_CHICKEN_PIZZA,
	Item.RAW_PANCAKE: Item.HOT_PANCAKE,
	Item.RAW_COCOA_PANCAKE: Item.HOT_COCOA_PANCAKE,
	Item.RAW_HONEY_CAKE: Item.HOT_HONEY_CAKE,
	Item.RAW_COCOA_CAKE: Item.HOT_COCOA_CAKE,
	Item.RAW_CARROT_CAKE: Item.HOT_CARROT_CAKE,
	Item.RAW_BEEF_DUMPLINGS: Item.HOT_BEEF_DUMPLINGS,
	Item.RAW_CARROT_DUMPLINGS: Item.HOT_CARROT_DUMPLINGS,
	Item.CUT_FISH: Item.HOT_STEAMED_FISH,
	Item.CUT_CRAB: Item.HOT_STEAMED_CRAB,
	Item.RAW_SHRIMP_DUMPLINGS: Item.HOT_SHRIMP_DUMPLINGS,
}
const APPLIANCE := {
	Item.RAW_MANTOU: Kind.STEAM,
	Item.RAW_PORK_BAO: Kind.STEAM,
	Item.RAW_GREEN_BAO: Kind.STEAM,
	Item.RAW_BEEF_CARROT_BAO: Kind.STEAM,
	Item.RAW_SHRIMP_BAO: Kind.STEAM,
	Item.RAW_SCALLION_ROLL: Kind.STEAM,

	Item.LOBSTER_RAW: Kind.STEAM,
	Item.CLAM_RAW: Kind.SOUP,
	Item.SCALLOP_RAW: Kind.SEAFOOD_GRILL,
	Item.CUT_SQUID: Kind.SEAFOOD_GRILL,
	Item.BASE_7: Kind.OVEN,
	Item.BASE_15: Kind.OVEN,
	Item.BASE_23: Kind.OVEN,
	Item.RAW_PANCAKE: Kind.GRIDDLE,
	Item.RAW_COCOA_PANCAKE: Kind.GRIDDLE,
	Item.RAW_HONEY_CAKE: Kind.OVEN,
	Item.RAW_COCOA_CAKE: Kind.OVEN,
	Item.RAW_CARROT_CAKE: Kind.OVEN,
	Item.RAW_BEEF_DUMPLINGS: Kind.STEAM,
	Item.RAW_CARROT_DUMPLINGS: Kind.STEAM,
	Item.CUT_FISH: Kind.STEAM,
	Item.CUT_CRAB: Kind.STEAM,
	Item.RAW_SHRIMP_DUMPLINGS: Kind.STEAM,
}
const FORMULAS := {7: 2097152, 15: 4194304, 23: 8388608, 96: 16777216, 352: 33554432, 224: 67108864, 480: 134217728, 736: 268435456, 1056: 536870912, 544: 1073741824, 2080: 4294967296}


# Dedicated bakery production chain. All values remain in the existing slot
# state and authoritative timer; older MIXER, PREP, STEAM and recipes remain.
const BAO_KINDS := [Kind.BAO_MIX, Kind.BAO_PROOF, Kind.BAO_ROLL, Kind.BAO_FORM, Kind.BAO_CRIMP]
const BAO_RAW := [Item.RAW_MANTOU, Item.RAW_PORK_BAO, Item.RAW_GREEN_BAO, Item.RAW_BEEF_CARROT_BAO, Item.RAW_SHRIMP_BAO, Item.RAW_SCALLION_ROLL]
const BAO_HOT := [Item.HOT_MANTOU, Item.HOT_PORK_BAO, Item.HOT_GREEN_BAO, Item.HOT_BEEF_CARROT_BAO, Item.HOT_SHRIMP_BAO, Item.HOT_SCALLION_ROLL]
const BAO_FILL := {
	Item.CUT_PORK: Item.RAW_PORK_BAO,
	Item.GREEN_FILL: Item.RAW_GREEN_BAO,
	Item.BEEF_FILL: Item.RAW_BEEF_CARROT_BAO,
	Item.CUT_SHRIMP: Item.RAW_SHRIMP_BAO,
	Item.CUT_SPRING_ONION: Item.RAW_SCALLION_ROLL,
}
const BAO_MIX_OUTPUT := {
	Item.FLOUR: Item.BAO_KNEADED,
	Item.GREEN_FILL_UNMIXED: Item.GREEN_FILL,
	Item.BEEF_FILL_UNMIXED: Item.BEEF_FILL,
}
const BAO_MIX_FIRST := [Item.CUT_BOK_CHOY, Item.CUT_MUSHROOM, Item.CUT_BEEF, Item.CUT_CARROT]
const BAO_PROOF_TIME := 6.0
const BAO_ROLL_TIME := 2.0
const BAO_FORM_TIME := 2.0

static func bao_pair(a: Item, b: Item) -> Item:
	if (a == Item.CUT_BOK_CHOY and b == Item.CUT_MUSHROOM) or (b == Item.CUT_BOK_CHOY and a == Item.CUT_MUSHROOM):
		return Item.GREEN_FILL_UNMIXED
	if (a == Item.CUT_BEEF and b == Item.CUT_CARROT) or (b == Item.CUT_BEEF and a == Item.CUT_CARROT):
		return Item.BEEF_FILL_UNMIXED
	return Item.EMPTY

func bao_can_use(slot: Slot, held: Item) -> bool:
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

func _bao_can_take(slot: Slot) -> bool:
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

func bao_hint(slot: Slot) -> String:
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

func _advance_bao(slot: Slot, step: float) -> void:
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
		if kind == Kind.PIZZA_TRAY:
			item = Item.TRAY_0
		elif kind == Kind.MIXER:
			item = Item.BOWL
		elif kind == Kind.RANGE:
			item = Item.POT
		elif kind == Kind.PAN:
			item = Item.SKILLET
		elif kind == Kind.CATCH:
			item = stock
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
var grains: Array[int] = []
var _next_order := 0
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
# A small local decision, never serialized and never supplied by a remote peer.
# Preview, hints and the authoritative command share this classification.
enum HandAction {
	REJECT, HOLD, CRIMP, BAO_TRANSFER, CATCH_TAKE, RINSE_PLACE, RINSE_TAKE,
	DIRTY_TRANSFER, PLATE_SWAP, SPECIAL, MERGE_PLATES, COMBINE,
	CRATE_TAKE, PREP_TRANSFER, STOVE_TRANSFER, SERVE, SURFACE_TAKE,
	SURFACE_PLACE, DISCARD, RACK_TRANSFER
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


func resolve_hand_plan(actor: int, id: StringName) -> Vector3i:
	var slot: Slot = slots.get(id)
	if slot == null:
		return _decision(HandAction.REJECT)
	var held := held_item(actor)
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
	if plate not in PLATE_MASK or ingredient not in PLATE_PARTS:
		return Item.EMPTY
	var current:int = PLATE_MASK[plate]
	var added:int = PLATE_PARTS[ingredient]
	if current & added:
		return Item.EMPTY
	var mask := current | added
	for recipe in rules.recipes:
		if (mask & recipe.components) == mask:
			var result = PLATE_MASK.find_key(mask)
			return result if result != null else Item.EMPTY
	return Item.EMPTY


func rack_count(slot: Slot) -> int:
	if slot.kind == Kind.PLATES and rules.plate_stock == 0:
		return UNLIMITED_DISPLAY
	return slot.stack


func _change_rack(slot: Slot, delta: int) -> void:
	if slot.kind != Kind.PLATES or rules.plate_stock > 0:
		slot.stack += delta


func heat_time(slot: Slot) -> float:
	if slot.kind == Kind.OVEN:
		return rules.bake_time
	if slot.kind == Kind.STEAM:
		return rules.steam_time
	return rules.boil_time if slot.kind in [Kind.RANGE, Kind.SOUP] else rules.cook_time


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
	hands[actor] = Item.TRAY_0 if on_tray(item) else Item.BOWL if bowl(item) else Item.PLATE if item in PLATE_MASK else (Item.POT if item in POTS else _empty_vessel(item))
	pot_times[actor] = 0
	if hands[actor] != item:
		food_discarded += 1


func assemble(base: Item, extra: Item) -> Item:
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


func bowl(item: Item) -> bool:
	return item in MIX.values() or (item in CONTENTS and not (CONTENTS[item] & 1))


static func on_tray(item: Item) -> bool:
	return item in TRAYS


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
	if item in FULL_POTS:
		return Item.POT
	if item in SKILLETS:
		return Item.SKILLET
	return Item.EMPTY


func _combine(actor: int, slot: Slot, held: Item) -> bool:
	return _apply_food_plan(actor, slot, held, _combine_food_plan(slot, held))


func loaded_pot(grain: Item) -> Item:
	return Item.PASTA_RAW if grain == Item.PASTA else Item.POT_RAW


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


func can_use(actor: int, id: StringName) -> bool:
	return resolve_hand(actor, id) != HandAction.REJECT


func action_hint(actor_id: int, station_id: StringName, resolved := -1) -> String:
	var slot: Slot = slots.get(station_id)
	if slot == null:
		return ""
	var held := held_item(actor_id)
	var action: int = resolve_hand(actor_id, station_id) if resolved < 0 else resolved
	if slot.kind in BAO_KINDS:
		return bao_hint(slot)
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
			return "Place pizza tray"
		if not held:
			return "Take pizza tray"
		return "Add topping" if action == HandAction.SPECIAL else "Check the toppings"
	if slot.kind == Kind.OVEN:
		if slot.item in [Item.TRAY_0, Item.BURNT_TRAY]:
			return "Take pizza tray"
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
	if slot.kind in BAO_KINDS:
		_advance_bao(slot,step)
		return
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
			if slot.item in COOKED or slot.item in COOKED.values():
				slot.timer += step
				if slot.timer >= heat_time(slot) + rules.burn_grace:
					slot.item = Item.BAO_BURNT if slot.item in BAO_RAW or slot.item in BAO_HOT else Item.BURNT_TRAY if on_tray(slot.item) or (slot.item in COOKED.values() and on_tray(COOKED.find_key(slot.item))) else Item.BURNT
					food_burned += 1
				elif slot.timer >= heat_time(slot) and slot.item in COOKED:
					slot.item = COOKED[slot.item]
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
func round_index() -> int:
	var index := 0
	for boundary in rules.round_ends:
		if served >= boundary:
			index += 1
	return mini(index, rules.round_ends.size() - 1)


func _update_orders(previous := 0.0) -> void:
	if not rules.round_ends.is_empty():
		for ticket in orders.duplicate():
			if ticket.expires_at <= elapsed:
				missed += 1
				streak = 0
				var penalty := mini(score, rules.expiry_penalty)
				score -= penalty
				late_deductions += penalty
				ticket.expires_at = elapsed + rules.ticket_lifetime
		while _next_order < rules.round_ends[round_index()] and orders.size() < Rules.DISPLAY_ORDER_LIMIT:
			orders.append(Ticket.new(rules.recipes[rules.order_schedule[_next_order].y], elapsed + rules.ticket_lifetime))
			_next_order += 1
		return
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
