extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Item := State.Item
const Kind := State.Kind
const Ingredients := preload("res://ui/ingredient_icons.gd")
const OrderCard := preload("res://ui/order_card.gd")
const Proto := preload("res://tests/fixtures/seafood/crab_kitchen.tscn")
const Original := preload("res://levels/level_38/kitchen.tscn")
var kitchen: Kitchen
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + name)

func _approach(id: StringName, duration := 0.0) -> bool:
	var station := kitchen.stations.get(id) as Kitchen.Station
	if not station:
		return false
	var cook := kitchen.cooks[1]
	for dir in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var at: Vector3 = station.position + dir * 1.03
		if not kitchen.flight._clear(at):
			continue
		cook.position = at
		cook.face(-dir)
		if kitchen.target_for(cook) != id:
			continue
		if kitchen.state.can_use(1, id) and kitchen.try_interact(1, id):
			if duration > 0:
				kitchen.advance_work(duration + 0.001, {1:id})
			kitchen.refresh_world()
			return true
	return false

func _use(id: StringName, duration := 0.0) -> void:
	_check(_approach(id, duration), "Use " + id)

func _cut(id: StringName, raw: State.Item, cut: State.Item) -> void:
	var s := kitchen.state
	_use(id)
	_check(s.held_item(1) == raw, "crate supplies " + id)
	_use(&"prep", s.rules.chop_time)
	_check(s.slots[&"prep"].item == cut, "chopped " + id)
	_use(&"prep")
	_check(s.held_item(1) == cut, "collect prepared portion")

func _steam_and_plate(cooked: State.Item, dish: State.Item) -> void:
	var s := kitchen.state
	_use(&"steam")
	_check(s.held_item(1) == Item.EMPTY, "steamer consumes hand item")
	kitchen.advance_work(s.rules.steam_time + 0.001, {})
	kitchen.refresh_world()
	_check(s.slots[&"steam"].item == cooked, "steaming produces correct hot portion")
	_use(&"plates")
	_check(s.held_item(1) == Item.PLATE, "take clean plate")
	_use(&"steam")
	_check(s.held_item(1) == dish and s.slots[&"steam"].item == Item.EMPTY, "plate the hot portion once")
	_use(&"hatch")
	_check(s.served == 1 and s.held_item(1) == Item.EMPTY, "serve matching dish")

func _install(scene: PackedScene, mask: int) -> void:
	kitchen = scene.instantiate() as Kitchen
	var selected = null
	for recipe in kitchen.level_rules.recipes:
		if recipe.components == mask:
			selected = recipe
			break
	_check(selected != null, "recipe registered")
	var rules: State.Rules = kitchen.level_rules.duplicate()
	var selected_recipes: Array[State.Recipe] = [selected]
	rules.recipes = selected_recipes
	var schedule: Array[Vector2i] = [Vector2i(0,0)]
	rules.order_schedule = schedule
	rules.minimum_deliveries = 1
	rules.star_scores = Vector3i(30,60,90)
	kitchen.level_rules = rules
	root.add_child(kitchen)
	await process_frame
	kitchen.set_physics_process(false)
	kitchen.start_shift(false, false)
	_check(kitchen.state.orders.size() == 1 and kitchen.level_rules.validation_error().is_empty(), "single ticket valid")

func _dispose() -> void:
	kitchen.queue_free()
	await process_frame

func _run() -> void:
	_check(Item.CRAB == 230 and Item.CUT_CRAB == 231 and Item.HOT_STEAMED_CRAB == 232 and Item.STEAMED_CRAB_DISH == 233, "append IDs only")
	_check(State.Item.size() == State.ITEM_NAMES.size(), "item name table length")
	_check(Ingredients.for_item(Item.CRAB) != null and Ingredients.for_item(Item.CUT_CRAB) != null, "raw and cut icon")
	_check(OrderCard.ICONS.has(State.Recipe.STEAMED_CRAB), "order card icon")
	await _install(Proto, State.Recipe.STEAMED_CRAB)
	_cut(&"crab", Item.CRAB, Item.CUT_CRAB)
	_steam_and_plate(Item.HOT_STEAMED_CRAB, Item.STEAMED_CRAB_DISH)
	kitchen.advance_work(kitchen.state.rules.duration, {})
	_check(kitchen.state.phase == State.Phase.FINISHED and kitchen.state.served == 1, "solo shift completes")
	await _dispose()
	await _install(Original, 2147483648)
	_cut(&"fish", Item.FISH, Item.CUT_FISH)
	_steam_and_plate(Item.HOT_STEAMED_FISH, Item.STEAMED_FISH_DISH)
	await _dispose()
	await _install(Original, 4294967296)
	_use(&"flour")
	_use(&"mixer")
	_cut(&"shrimp", Item.SHRIMP, Item.CUT_SHRIMP)
	_use(&"mixer")
	kitchen.advance_work(kitchen.state.rules.mix_time + 0.001, {})
	kitchen.refresh_world()
	_use(&"mixer")
	_check(kitchen.state.held_item(1) == Item.RAW_SHRIMP_DUMPLINGS, "shrimp dough mix")
	_use(&"steam")
	_use(&"mixer")
	kitchen.advance_work(kitchen.state.rules.steam_time + 0.001, {})
	kitchen.refresh_world()
	_check(kitchen.state.slots[&"steam"].item == Item.HOT_SHRIMP_DUMPLINGS, "shrimp dumplings steam")
	_use(&"plates")
	_use(&"steam")
	_check(kitchen.state.held_item(1) == Item.SHRIMP_DUMPLINGS_DISH, "shrimp dumplings plate")
	_use(&"hatch")
	_check(kitchen.state.served == 1, "shrimp dumplings served")
	await _dispose()
	print("SEAFOOD_CRAB_FLOW: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
