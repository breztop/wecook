extends Resource

const Recipe := preload("res://kitchen/rules/kitchen_recipe.gd")
const DISPLAY_ORDER_LIMIT := 4
const DEFAULT_DUEL_INTERVAL := 8
const DEFAULT_DUEL_LIFETIME := 32.0

const Difficulty := preload("res://kitchen/rules/difficulty.gd")
@export var duo: Difficulty = preload("res://levels/shared/difficulty.tres")
@export var trio: Difficulty
@export var quartet: Difficulty
@export var swap_spawns := false
@export var allow_falls := false
## Optional two-side bun pressing; ordinary form remains for scallion rolls.
@export var crimp_required := false
@export var respawn_seconds := 5.0
@export var floor_lifetime := 300.0
var profile: Difficulty
# A fixed timetable never pulls tickets forward or closes after the last delivery.
var fixed_schedule := false


func award(points: int, prior: int) -> int:
	if profile == null:
		return points + mini(prior, 4) * 15
	return roundi(points * profile.reward_scale) + mini(prior, profile.combo_limit) * profile.combo_bonus


func resolved(players: int):
	if players < 2 or players > 4:
		return self
	var result = duplicate()
	var tuning: Difficulty = [duo, trio, quartet][players - 2]
	if tuning == null:
		return self
	result.profile = tuning
	result.expiry_penalty = tuning.expiry_penalty
	var maximum := 0
	for i in order_schedule.size():
		maximum += result.award(recipes[order_schedule[i].y].points, i)
	var goals := Vector3(star_scores) * tuning.multipliers
	var ratio := minf(1, maximum * tuning.cap / maxf(goals.z, 1))
	result.star_scores = Vector3i(((goals * ratio / 5.0) + Vector3.ONE * 0.0001).floor()) * 5
	return result


@export var duration := 165.0
@export var ticket_lifetime := 47.0
# Score-race pacing; existing venues retain their original 8s / 32s.
@export var duel_interval := DEFAULT_DUEL_INTERVAL
@export var duel_ticket_lifetime := DEFAULT_DUEL_LIFETIME
@export var chop_time := 4.6
@export var cook_time := 6.5
@export var boil_time := 11.0
@export var burn_grace := 16.0
@export var mix_time := 4.0
@export var bake_time := 9.0
@export var steam_time := 8.0
@export var round_ends := PackedInt32Array()
@export var wash_time := 1.8
## Zero gives an unlimited rack in automatic return kitchens.
@export var plate_stock := 2
@export var auto_plates := false
@export var star_scores := Vector3i(340, 560, 780)
@export var minimum_deliveries := 3
@export var expiry_penalty := 15
@export var recipes: Array[Recipe] = []

# x is the issue time in seconds. y indexes recipes.
@export var order_schedule: Array[Vector2i] = []


func validation_error() -> String:
	if duel_interval < 1 or duel_ticket_lifetime <= 0.0:
		return "Race schedule timers must be positive."
	if minf(minf(duration, ticket_lifetime), minf(chop_time, cook_time)) <= 0.0 \
			or boil_time <= 0.0 or burn_grace <= 0.0 or wash_time <= 0.0:
		return "Shift and station timers must be positive."
	var last_end := 0
	for boundary in round_ends:
		if boundary <= last_end:
			return "Round boundaries must increase."
		last_end = boundary
	if last_end and last_end != order_schedule.size():
		return "Final round must cover every ticket."
	if minf(mix_time, minf(bake_time, steam_time)) <= 0 or respawn_seconds <= 0 or floor_lifetime <= 0:
		return "Invalid floor or respawn timer."
	if plate_stock < 0 or (plate_stock == 0 and not auto_plates) or minimum_deliveries < 1 or minimum_deliveries > order_schedule.size():
		return "The level needs plates and a reachable delivery goal."
	if expiry_penalty < 0 or star_scores.x <= 0 or star_scores.x >= star_scores.y or star_scores.y >= star_scores.z:
		return "Star thresholds must increase and penalties must be nonnegative."
	var known_masks: Array[int] = []
	for recipe in recipes:
		if recipe == null or recipe.title.is_empty() or recipe.ingredients.is_empty() \
				or recipe.components not in Recipe.VALID \
				or recipe.components in known_masks or recipe.points <= 0:
			return "Each recipe needs a name, unique ingredients and positive points."
		known_masks.append(recipe.components)
	if recipes.is_empty():
		return "Add a recipe for the practice ticket."
	if profile and (profile.combo_bonus < 0 or profile.combo_limit < 0 or profile.reward_scale <= 0 or profile.cap <= 0 or profile.cap > 1):
		return "Invalid difficulty profile."
	var previous := -1
	var maximum_score := 0
	for index in order_schedule.size():
		var entry := order_schedule[index]
		if entry.x < 0 or entry.x < previous or entry.x >= duration:
			return "Orders must be scheduled in chronological order within the shift."
		if entry.y < 0 or entry.y >= recipes.size():
			return "An order references a missing recipe."
		maximum_score += award(recipes[entry.y].points, index)
		previous = entry.x
	if maximum_score < star_scores.z:
		return "The three-star threshold exceeds the maximum available points."
	return ""
