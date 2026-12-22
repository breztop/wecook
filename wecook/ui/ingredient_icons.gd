extends RefCounted

const State := preload("res://kitchen/rules/kitchen_state.gd")
const Item := State.Item
const Recipe := State.Recipe
const RAW := {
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
	Recipe.PEPPER: Item.PEPPER, Recipe.MUSHROOM | Recipe.SAUTEED_MUSHROOM: Item.MUSHROOM,
	Recipe.FISH | Recipe.SEARED_FISH: Item.FISH, Recipe.SHRIMP | Recipe.SEARED_SHRIMP: Item.SHRIMP,
	Recipe.CUCUMBER: Item.CUCUMBER, Recipe.RICE: Item.RICE, Recipe.NORI: Item.NORI,
	Recipe.PASTA: Item.PASTA, Recipe.SAUCE | Recipe.TOMATO: Item.TOMATO,
	Recipe.LETTUCE: Item.LETTUCE, Recipe.FRIES: Item.POTATO, Recipe.NUGGETS: Item.CHICKEN,
	Recipe.BEEF: Item.BEEF, Recipe.WRAP: Item.WRAP,
}


static func for_item(item: State.Item) -> Texture2D:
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
