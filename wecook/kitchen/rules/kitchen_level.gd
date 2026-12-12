extends Resource

const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")
const Ingredient := preload("res://kitchen/rules/kitchen_ingredient.gd")
const DISPLAY_ORDER_LIMIT := 4
const MAX_INGREDIENTS := 16

## Ingredients this level stocks. The order fixes each ingredient's bit inside a
## recipe mask, so keep it stable once a level ships.
@export var ingredients: Array[Ingredient] = []
@export var recipes: Array[Recipe] = []
@export var duration := 165.0
@export var ticket_lifetime := 47.0
@export var chop_time := 1.2
@export var cook_time := 4.0
@export var burn_grace := 16.0
@export var wash_time := 1.8
## Plates the level owns in total, wherever they start.
@export var plate_stock := 4
## Counters that start the shift holding a clean plate.
@export var plate_slots: Array[StringName] = []
## Seconds a served plate takes to come back clean on a level with no sink.
## Zero means the level washes plates by hand at a sink.
@export var plate_return_time := 0.0
@export var star_scores := Vector3i(340, 560, 780)
@export var minimum_deliveries := 3
@export var expiry_penalty := 15
## Official first levels hold the clock until the first dish goes out.
@export var start_on_first_serve := false

# x is the issue time in seconds. y indexes recipes.
@export var order_schedule: Array[Vector2i] = []


func ingredient_index(id: StringName) -> int:
	for index in ingredients.size():
		var ingredient := ingredients[index]
		if ingredient != null and ingredient.id == id:
			return index
	return -1


## One bit per ingredient the recipe uses.
func recipe_mask(recipe: Recipe) -> int:
	var mask := 0
	if recipe == null:
		return mask
	for id in recipe.components:
		var index := ingredient_index(id)
		if index >= 0:
			mask |= 1 << index
	return mask


## "Chopped fish · Cooked rice · Raw nori"
func recipe_line(recipe: Recipe) -> String:
	var parts: Array[String] = []
	if recipe != null:
		for id in recipe.components:
			var index := ingredient_index(id)
			if index >= 0:
				parts.append(ingredients[index].label(ingredients[index].plate_form))
	return " · ".join(parts)


func validation_error() -> String:
	if minf(minf(duration, ticket_lifetime), minf(chop_time, cook_time)) <= 0.0 \
			or burn_grace <= 0.0 or wash_time <= 0.0:
		return "Shift and station timers must be positive."
	if plate_stock < 1 or plate_slots.size() > plate_stock:
		return "The level needs plates and enough counters to hold them."
	if plate_return_time < 0.0:
		return "Plate return time cannot be negative."
	if minimum_deliveries < 1 or minimum_deliveries > order_schedule.size():
		return "The level needs a reachable delivery goal."
	if expiry_penalty < 0 or star_scores.x <= 0 or star_scores.x >= star_scores.y or star_scores.y >= star_scores.z:
		return "Star thresholds must increase and penalties must be nonnegative."
	if ingredients.is_empty() or ingredients.size() > MAX_INGREDIENTS:
		return "A level needs between one and %d ingredients." % MAX_INGREDIENTS
	var known_ids := {}
	for ingredient in ingredients:
		if ingredient == null or ingredient.id.is_empty() or ingredient.title.is_empty():
			return "Every ingredient needs an id and a title."
		if known_ids.has(ingredient.id):
			return "Ingredient ids must be unique."
		known_ids[ingredient.id] = true
	if recipes.is_empty():
		return "The level needs at least one recipe."
	var known_masks: Array[int] = []
	for recipe in recipes:
		if recipe == null or recipe.title.is_empty() or recipe.components.is_empty() or recipe.points <= 0:
			return "Each recipe needs a name, ingredients and positive points."
		var mask := 0
		var seen := {}
		for id in recipe.components:
			var index := ingredient_index(id)
			if index < 0 or seen.has(id):
				return "A recipe lists an unknown or repeated ingredient."
			seen[id] = true
			mask |= 1 << index
		if mask in known_masks:
			return "Two recipes use the same ingredients."
		known_masks.append(mask)
	var active: Array[float] = []
	var previous := -1
	var maximum_score := 0
	for index in order_schedule.size():
		var entry := order_schedule[index]
		if entry.x < 0 or entry.x < previous or entry.x >= duration:
			return "Orders must be scheduled in chronological order within the shift."
		if entry.y < 0 or entry.y >= recipes.size():
			return "An order references a missing recipe."
		while not active.is_empty() and active[0] <= entry.x:
			active.pop_front()
		active.append(entry.x + ticket_lifetime)
		if active.size() > DISPLAY_ORDER_LIMIT:
			return "The order rail cannot show every overlapping ticket."
		maximum_score += recipes[entry.y].points + mini(index, 4) * 15
		previous = entry.x
	if maximum_score < star_scores.z:
		return "The three-star threshold exceeds the maximum available points."
	return ""
