extends Panel

const ICONS := {
	1: preload("res://ui/icons/pepper.svg"),
	2: preload("res://ui/icons/mooncap.svg"),
	3: preload("res://ui/icons/duo.svg"),
}
const MINT := Color("#8ef1d8")
const CORAL := Color("#ff9d91")


func display(ticket) -> void:
	var color := CORAL if ticket.urgent else MINT
	$IngredientArt.texture = ICONS[ticket.components]
	$DishName.text = ticket.title
	$DishName.add_theme_color_override("font_color", MINT if ticket.can_serve else Color.WHITE)
	$Recipe.text = ticket.ingredients
	$Remaining.text = ticket.remaining
	$Remaining.add_theme_color_override("font_color", color)
	$Patience.visible = ticket.timed
	$Patience.value = ticket.fraction * 100.0
	$Patience.modulate = Color(1, 0.35, 0.35) if ticket.urgent else Color.WHITE
