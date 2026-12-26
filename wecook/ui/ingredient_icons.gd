extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const Recipe := State.Recipe
const RAW := {
	Item.PORK: preload("res://assets/ui/icons/ingredients/pork.svg"),
	Item.BOK_CHOY: preload("res://assets/ui/icons/ingredients/bok_choy.svg"),
	Item.SPRING_ONION: preload("res://assets/ui/icons/ingredients/spring_onion.svg"),

	Item.DIRTY_FISH: preload("res://assets/ui/icons/ingredients/fish.svg"),
	Item.DIRTY_SHRIMP: preload("res://assets/ui/icons/ingredients/shrimp.svg"),
	Item.SCALLOP_RAW: preload("res://assets/ui/icons/ingredients/scallop.svg"),
	Item.SQUID_RAW: preload("res://assets/ui/icons/ingredients/squid.svg"),
	Item.LOBSTER_RAW: preload("res://assets/ui/icons/ingredients/lobster.svg"),
	Item.CLAM_RAW: preload("res://assets/ui/icons/ingredients/clam.svg"),
	Item.DIRTY_LOBSTER: preload("res://assets/ui/icons/ingredients/lobster.svg"),
	Item.DIRTY_CRAB: preload("res://assets/ui/icons/ingredients/crab.svg"),
	Item.DIRTY_CLAM: preload("res://assets/ui/icons/ingredients/clam.svg"),
	Item.CRAB: preload("res://assets/ui/icons/ingredients/crab.svg"),
	Item.BUN: preload("res://assets/ui/icons/ingredients/bun.svg"),
	Item.CHEESE: preload("res://assets/ui/icons/ingredients/cheese.svg"),
	Item.DOUGH: preload("res://assets/ui/icons/ingredients/dough.svg"),
	Item.SAUSAGE: preload("res://assets/ui/icons/ingredients/sausage.svg"),
	Item.FLOUR: preload("res://assets/ui/icons/ingredients/flour.svg"),
	Item.EGG: preload("res://assets/ui/icons/ingredients/egg.svg"),
	Item.HONEY: preload("res://assets/ui/icons/ingredients/honey.svg"),
	Item.CARROT: preload("res://assets/ui/icons/ingredients/carrot.svg"),
	Item.CHOCOLATE: preload("res://assets/ui/icons/ingredients/chocolate.svg"),
	Item.BEEF: preload("res://assets/ui/icons/ingredients/beef.svg"),
	Item.CHICKEN: preload("res://assets/ui/icons/ingredients/chicken.svg"),
	Item.CUCUMBER: preload("res://assets/ui/icons/ingredients/cucumber.svg"),
	Item.FISH: preload("res://assets/ui/icons/ingredients/fish.svg"),
	Item.LETTUCE: preload("res://assets/ui/icons/ingredients/lettuce.svg"),
	Item.MUSHROOM: preload("res://assets/ui/icons/ingredients/mushroom.svg"),
	Item.NORI: preload("res://assets/ui/icons/ingredients/nori.svg"),
	Item.PASTA: preload("res://assets/ui/icons/ingredients/pasta.svg"),
	Item.PEPPER: preload("res://assets/ui/icons/ingredients/pepper.svg"),
	Item.POTATO: preload("res://assets/ui/icons/ingredients/potato.svg"),
	Item.RICE: preload("res://assets/ui/icons/ingredients/rice.svg"),
	Item.SHRIMP: preload("res://assets/ui/icons/ingredients/shrimp.svg"),
	Item.TOMATO: preload("res://assets/ui/icons/ingredients/tomato.svg"),
	Item.WRAP: preload("res://assets/ui/icons/ingredients/wrap.svg"),
}
const PARTS := {
	Recipe.PORK_BAO: Item.PORK,
	Recipe.GREEN_BAO: Item.BOK_CHOY,
	Recipe.SCALLION_ROLL: Item.SPRING_ONION,
	Recipe.STEAMED_LOBSTER: Item.LOBSTER_RAW,
	Recipe.CLAM_SOUP: Item.CLAM_RAW,
	Recipe.GARLIC_SCALLOPS: Item.SCALLOP_RAW,
	Recipe.GRILLED_SQUID: Item.SQUID_RAW,

	Recipe.STEAMED_CRAB: Item.CRAB,
	536870912 | Recipe.BEEF_CARROT_BAO: Item.BEEF,
	1342177280 | Recipe.BEEF_CARROT_BAO: Item.CARROT,
	8388608: Item.CHICKEN,
	167772160: Item.CHOCOLATE,
	14680064: Item.DOUGH,
	520093696: Item.EGG,
	2147483648: Item.FISH,
	6425673728 | Recipe.MANTOU | Recipe.PORK_BAO | Recipe.GREEN_BAO | Recipe.BEEF_CARROT_BAO | Recipe.SHRIMP_BAO | Recipe.SCALLION_ROLL: Item.FLOUR,
	469762048: Item.HONEY,
	4194304: Item.SAUSAGE,
	4294967296 | Recipe.SHRIMP_BAO: Item.SHRIMP,
	262144: Item.CHICKEN, 524288: Item.BUN, 1048576 | 14680064: Item.CHEESE,
	Recipe.PEPPER: Item.PEPPER, Recipe.MUSHROOM | Recipe.SAUTEED_MUSHROOM | Recipe.GREEN_BAO: Item.MUSHROOM,
	Recipe.FISH | Recipe.SEARED_FISH: Item.FISH, Recipe.SHRIMP | Recipe.SEARED_SHRIMP: Item.SHRIMP,
	Recipe.CUCUMBER: Item.CUCUMBER, Recipe.RICE: Item.RICE, Recipe.NORI: Item.NORI,
	Recipe.PASTA: Item.PASTA, Recipe.SAUCE | Recipe.TOMATO | 14680064: Item.TOMATO,
	Recipe.LETTUCE: Item.LETTUCE, Recipe.FRIES: Item.POTATO, Recipe.NUGGETS: Item.CHICKEN,
	Recipe.BEEF: Item.BEEF, Recipe.WRAP: Item.WRAP,
}


static func for_item(item: State.Item) -> Texture2D:
	if item in [Item.HOT_STEAMED_LOBSTER, Item.STEAMED_LOBSTER_DISH]:
		return RAW[Item.LOBSTER_RAW]
	if item in [Item.HOT_CLAM_SOUP, Item.CLAM_SOUP_DISH]:
		return RAW[Item.CLAM_RAW]
	if item in [Item.HOT_GARLIC_SCALLOPS, Item.GARLIC_SCALLOPS_DISH]:
		return RAW[Item.SCALLOP_RAW]
	if item in [Item.HOT_GRILLED_SQUID, Item.GRILLED_SQUID_DISH]:
		return RAW[Item.SQUID_RAW]
	if item in [Item.HOT_STEAMED_CRAB, Item.STEAMED_CRAB_DISH]:
		return RAW[Item.CRAB]
	if State.on_tray(item):
		return null
	if item in [Item.POT_RAW, Item.POT_READY]:
		return RAW[Item.RICE]
	if item in [Item.PASTA_RAW, Item.PASTA_READY]:
		return RAW[Item.PASTA]
	if item in State.CHOPPED:
		item = State.CHOPPABLE[State.CHOPPED.find(item)]
	elif item in State.FRYING:
		item = State.FRYING[item]
	if item in State.HOT:
		for mask in PARTS:
			if State.PLATE_PARTS[item] & mask:
				return RAW[PARTS[mask]]
	return RAW.get(item)


# Match the ordering used on order cards, even for incomplete trays and bowls.
static func components_for(item: State.Item) -> Array[Texture2D]:
	var icons: Array[Texture2D] = []
	var base: int = State.MIX.find_key(item) if item in State.MIX.values() else item
	var mask: int = State.TRAYS.get(base, State.CONTENTS.get(base, 0))
	var parts: int = State.PLATE_MASK.get(item, State.PLATE_PARTS.get(item, 0))
	var actual := {}
	if mask:
		for input in State.INPUTS:
			if mask & State.INPUTS[input]:
				actual[for_item(input)] = true
	for key in PARTS:
		var texture: Texture2D = RAW[PARTS[key]]
		if (parts & key or actual.has(texture)) and not icons.has(texture):
			icons.append(texture)
	if icons.size() < 2 and not State.on_tray(item) and base not in State.CONTENTS:
		icons.clear()
	return icons
