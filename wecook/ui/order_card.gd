extends Panel

const ICONS := {
	1: preload("res://ui/icons/pepper.svg"),
	2: preload("res://ui/icons/mooncap.svg"),
	3: preload("res://ui/icons/duo.svg"),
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
	_last_components = ticket.components
	_last_ready = ticket.can_serve
	_last_urgent = ticket.urgent
	$IngredientArt.texture = ICONS[ticket.components]
	$DishName.text = ticket.title
	$DishName.add_theme_color_override("font_color", Color("#00797a") if ticket.can_serve else Color("#392438"))
	$Recipe.text = ticket.ingredients
	$Remaining.add_theme_color_override("font_color", Color("#d53929") if ticket.urgent else Color("#00797a"))
	$Alert.visible = ticket.urgent
	$Patience.visible = ticket.timed
	$Patience.size.x = 91 if ticket.urgent else 123
	$Patience.modulate = Color(1, 0.48, 0.34) if ticket.urgent else Color.WHITE
