extends Panel

const Ingredients := preload("res://ui/ingredient_icons.gd")
const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")
const ICONS := {
	Recipe.MANTOU: preload("res://assets/ui/icons/mantou.svg"),
	Recipe.PORK_BAO: preload("res://assets/ui/icons/pork_bao.svg"),
	Recipe.GREEN_BAO: preload("res://assets/ui/icons/green_bao.svg"),
	Recipe.BEEF_CARROT_BAO: preload("res://assets/ui/icons/beef_carrot_bao.svg"),
	Recipe.SHRIMP_BAO: preload("res://assets/ui/icons/shrimp_bao.svg"),
	Recipe.SCALLION_ROLL: preload("res://assets/ui/icons/scallion_roll.svg"),

	Recipe.STEAMED_LOBSTER: preload("res://assets/ui/icons/steamed_lobster.svg"),
	Recipe.CLAM_SOUP: preload("res://assets/ui/icons/clam_soup.svg"),
	Recipe.GARLIC_SCALLOPS: preload("res://assets/ui/icons/garlic_scallops.svg"),
	Recipe.GRILLED_SQUID: preload("res://assets/ui/icons/grilled_squid.svg"),

	Recipe.SHRIMP_SUSHI: preload("res://assets/ui/icons/shrimp_sushi.svg"),
	Recipe.STEAMED_CRAB: preload("res://assets/ui/icons/steamed_crab.svg"),
	393248: preload("res://assets/ui/icons/chicken_wrap.svg"),
	532480: preload("res://assets/ui/icons/burger.svg"),
	1581056: preload("res://assets/ui/icons/cheeseburger.svg"),
	1581568: preload("res://assets/ui/icons/green_burger.svg"),
	534016: preload("res://assets/ui/icons/garden_burger.svg"),
	116: preload("res://assets/ui/icons/deluxe_roll.svg"),
	2097152: preload("res://assets/ui/icons/pizza.svg"),
	4194304: preload("res://assets/ui/icons/salami_pizza.svg"),
	8388608: preload("res://assets/ui/icons/chicken_pizza.svg"),
	16777216: preload("res://assets/ui/icons/pancake.svg"),
	33554432: preload("res://assets/ui/icons/cocoa_pancake.svg"),
	67108864: preload("res://assets/ui/icons/honey_cake.svg"),
	134217728: preload("res://assets/ui/icons/cocoa_cake.svg"),
	268435456: preload("res://assets/ui/icons/carrot_cake.svg"),
	536870912: preload("res://assets/ui/icons/beef_dumplings.svg"),
	1073741824: preload("res://assets/ui/icons/carrot_dumplings.svg"),
	2147483648: preload("res://assets/ui/icons/steamed_fish.svg"),
	4294967296: preload("res://assets/ui/icons/shrimp_dumplings.svg"),
	Recipe.TOMATO_PASTA: preload("res://assets/ui/icons/tomato_pasta.svg"),
	Recipe.SALAD: preload("res://assets/ui/icons/salad.svg"),
	Recipe.TOMATO_SALAD: preload("res://assets/ui/icons/tomato_salad.svg"),
	Recipe.GARDEN_SALAD: preload("res://assets/ui/icons/garden_salad.svg"),
	Recipe.FRIES: preload("res://assets/ui/icons/fries.svg"),
	Recipe.NUGGETS: preload("res://assets/ui/icons/nuggets.svg"),
	Recipe.COMBO: preload("res://assets/ui/icons/combo.svg"),
	Recipe.BEEF_PASTA: preload("res://assets/ui/icons/beef_pasta.svg"),
	Recipe.SEAFOOD_PASTA: preload("res://assets/ui/icons/seafood_pasta.svg"),
	Recipe.MUSHROOM_PASTA: preload("res://assets/ui/icons/mushroom_pasta.svg"),
	Recipe.BEEF_WRAP: preload("res://assets/ui/icons/beef_wrap.svg"),
	Recipe.MUSHROOM_WRAP: preload("res://assets/ui/icons/mushroom_wrap.svg"),

	Recipe.CUCUMBER_ROLL: preload("res://assets/ui/icons/cucumber_sushi.svg"),
	Recipe.FISH_ROLL: preload("res://assets/ui/icons/fish_sushi.svg"),
	Recipe.SHRIMP: preload("res://assets/ui/icons/shrimp_sashimi.svg"),
	Recipe.FISH: preload("res://assets/ui/icons/fish_sashimi.svg"),
	Recipe.PEPPER: preload("res://assets/ui/icons/pepper.svg"),
	Recipe.MUSHROOM: preload("res://assets/ui/icons/mooncap.svg"),
	Recipe.PEPPER | Recipe.MUSHROOM: preload("res://assets/ui/icons/duo.svg"),
}


var _last_components := -1
var _last_ready := false
var _last_urgent := false


func display(ticket) -> void:
	$Patience.value = ticket.fraction * 100.0
	$Remaining.text = ticket.remaining
	if (_last_components == ticket.components and _last_ready == ticket.can_serve
			and _last_urgent == ticket.urgent and $Patience.visible == ticket.timed
			and $DishName.text == ticket.title and $Recipe.text == ticket.ingredients):
		return
	if _last_components != ticket.components:
		_show_ingredients(ticket.components)
	_last_components = ticket.components
	_last_ready = ticket.can_serve
	_last_urgent = ticket.urgent
	$IngredientArt.texture = ICONS[ticket.components]
	$DishName.text = ticket.title
	# Keep the title inside its 135px column even for long localized dishes.
	var title_font: Font = $DishName.get_theme_font("font")
	var title_size := 18
	while title_size > 12 and title_font.get_string_size(tr(ticket.title), HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > 135.0:
		title_size -= 1
	$DishName.add_theme_font_size_override("font_size", title_size)
	$DishName.size.x = 135.0
	$DishName.scale.x = minf(1.0, 135.0 / maxf(135.0, $DishName.get_minimum_size().x))
	$DishName.add_theme_color_override("font_color", Color("#00797a") if ticket.can_serve else Color("#392438"))
	$Recipe.text = ticket.ingredients
	$Recipe.size.x = 135
	$Recipe.scale.x = minf(1.0, 135.0 / maxf(135, $Recipe.get_minimum_size().x))
	$Remaining.add_theme_color_override("font_color", Color("#d53929") if ticket.urgent else Color("#00797a"))
	$Alert.visible = ticket.urgent
	$Patience.visible = ticket.timed
	$Patience.size.x = 91 if ticket.urgent else 123
	var fill := get_theme_stylebox("fill", "ProgressBar").duplicate() as StyleBoxFlat
	fill.bg_color = Color("#d95e4a") if ticket.urgent else Color("#289e81")
	$Patience.add_theme_stylebox_override("fill", fill)


func _show_ingredients(components: int) -> void:
	var icons := $Ingredients
	for child in icons.get_children():
		child.hide()
	var index := 0
	for mask in Ingredients.PARTS:
		if not (components & mask):
			continue
		if index == icons.get_child_count():
			var icon := TextureRect.new()
			icon.name = "Ingredient%d" % index
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.custom_minimum_size = Vector2(19, 19)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icons.add_child(icon)
		var current := icons.get_child(index) as TextureRect
		current.texture = Ingredients.RAW[Ingredients.PARTS[mask]]
		current.show()
		index += 1
