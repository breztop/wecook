extends Panel

## One ticket on the HUD board. Pure display: the presenter decides what a
## ticket says, this card only decides how a dish, its ingredient line and its
## timer look. No recipe icons ship with the project yet, so the accent bar
## carries the dish colour and the text carries the short name.

const WARM := Color("#f6f1e6")
const MUTED := Color("#8c9ab4")
const AMBER := Color("#ffc374")
const CORAL := Color("#ff9d91")
const MINT := Color("#8ef1d8")

## One accent colour per recipe, so a ticket keeps the same stripe wherever it
## sits on the board. Indexes into the level's recipe list.
const DISH_COLORS := [
	Color("#ff8a72"),
	Color("#c9a3fa"),
	Color("#ffc374"),
	Color("#7fd6ff"),
]


class View:
	var dish := ""
	var ingredients := ""
	## Seconds left, or a negative number when the ticket has no timer.
	var seconds := -1
	var fraction := 1.0
	var urgent := false
	var can_serve := false
	## Bit mask of the ingredients this ticket asks for.
	var components := 0
	## Position of the recipe in the level's recipe list, used for the accent.
	var recipe_index := 0

	func time_text() -> String:
		return "" if seconds < 0 else "%ds" % seconds


@onready var accent: ColorRect = %Accent
@onready var dish_label: Label = %Dish
@onready var time_label: Label = %Time
@onready var badge: Panel = %Badge
@onready var ingredients_label: Label = %Ingredients
@onready var track: ColorRect = %Track
@onready var bar: ColorRect = %Fill


func display(view: View) -> void:
	accent.color = _accent_color(view)
	dish_label.text = view.dish
	dish_label.modulate = CORAL if view.urgent else (MINT if view.can_serve else WARM)
	badge.visible = view.urgent
	time_label.text = view.time_text()
	time_label.modulate = CORAL if view.urgent else AMBER
	ingredients_label.text = view.ingredients
	track.visible = view.seconds >= 0
	if track.visible:
		bar.size.x = track.size.x * clampf(view.fraction, 0.0, 1.0)
		bar.color = CORAL if view.urgent else (MINT if view.can_serve else AMBER)


func _accent_color(view: View) -> Color:
	if view.urgent:
		return CORAL
	if view.can_serve:
		return MINT
	return DISH_COLORS[view.recipe_index % DISH_COLORS.size()]
