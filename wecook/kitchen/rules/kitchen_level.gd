extends Resource

const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")
const DISPLAY_ORDER_LIMIT := 4

@export var duration := 165.0
@export var ticket_lifetime := 47.0
@export var chop_time := 1.2
@export var cook_time := 4.0
@export var burn_grace := 16.0
@export var wash_time := 1.8
@export var plate_stock := 2
@export var star_scores := Vector3i(340, 560, 780)
@export var minimum_deliveries := 3
@export var expiry_penalty := 15
@export var recipes: Array[Recipe] = []

# x is the issue time in seconds. y indexes recipes.
@export var order_schedule: Array[Vector2i] = []


func validation_error() -> String:
	if minf(minf(duration, ticket_lifetime), minf(chop_time, cook_time)) <= 0.0 \
			or burn_grace <= 0.0 or wash_time <= 0.0:
		return "Shift and station timers must be positive."
	if plate_stock < 1 or minimum_deliveries < 1 or minimum_deliveries > order_schedule.size():
		return "The level needs plates and a reachable delivery goal."
	if expiry_penalty < 0 or star_scores.x <= 0 or star_scores.x >= star_scores.y or star_scores.y >= star_scores.z:
		return "Star thresholds must increase and penalties must be nonnegative."
	var known_masks: Array[int] = []
	for recipe in recipes:
		if recipe == null or recipe.title.is_empty() or recipe.ingredients.is_empty() \
				or recipe.components < 1 or recipe.components > (Recipe.PEPPER | Recipe.MUSHROOM) \
				or recipe.components in known_masks or recipe.points <= 0:
			return "Each recipe needs a name, unique ingredients and positive points."
		known_masks.append(recipe.components)
	if recipes.is_empty() or recipes[0].components != Recipe.PEPPER:
		return "The practice ticket requires a pepper recipe in the first slot."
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
