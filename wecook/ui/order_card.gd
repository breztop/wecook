extends Panel

const ICONS := {
	1: preload("res://ui/icons/pepper.svg"),
	2: preload("res://ui/icons/mooncap.svg"),
	3: preload("res://ui/icons/duo.svg"),
}


func display(ticket) -> void:
	$IngredientArt.texture = ICONS[ticket.components]
	$DishName.text = ticket.title
	$DishName.add_theme_color_override("font_color", Color("#00797a") if ticket.can_serve else Color("#392438"))
	$Recipe.text = ticket.ingredients
	$Remaining.text = ticket.remaining
	$Remaining.add_theme_color_override("font_color", Color("#d53929") if ticket.urgent else Color("#00797a"))
	$Alert.visible = ticket.urgent
	$Patience.visible = ticket.timed
	$Patience.size.x = 91 if ticket.urgent else 123
	$Patience.value = ticket.fraction * 100.0
	$Patience.modulate = Color(1, 0.48, 0.34) if ticket.urgent else Color.WHITE
