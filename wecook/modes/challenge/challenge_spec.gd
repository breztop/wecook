extends Resource
## Pure authored challenge data; each scene references original shared kitchen resources.

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Station := Kitchen.Station

@export var id: StringName
@export var title_zh: String
@export var title_en: String
@export_multiline var brief_zh: String
@export_multiline var brief_en: String
@export var icon: Texture2D
@export_file("*.tscn") var kitchen_path: String
@export var base_level: int
@export var duration: float = 120.0
@export var plate_stock: int = 2
@export var auto_plates: bool = true
@export var recipe_indices: Array[int]
@export var replacement_counter: PackedScene
@export var replace_stations: Array[StringName]
@export var initial_items: Dictionary[StringName, StringName]
@export var no_waste: bool = true

func title() -> String:
	return title_zh if TranslationServer.get_locale().begins_with("zh") else title_en

func brief() -> String:
	return brief_zh if TranslationServer.get_locale().begins_with("zh") else brief_en

func create_kitchen() -> Kitchen:
	if kitchen_path.is_empty() or replacement_counter == null or recipe_indices.is_empty():
		return null
	var scene := load(kitchen_path) as PackedScene
	if scene == null:
		return null
	var world := scene.instantiate() as Kitchen
	if world == null:
		return null
	# Both source Resource and source instanced scene remain unchanged.
	var rules: State.Rules = world.level_rules.duplicate()
	var schedule: Array[Vector2i] = []
	for recipe_index in recipe_indices:
		if recipe_index < 0 or recipe_index >= rules.recipes.size():
			world.free()
			return null
		schedule.append(Vector2i(0, recipe_index))
	rules.order_schedule = schedule
	rules.round_ends = PackedInt32Array()
	rules.duration = duration
	rules.ticket_lifetime = duration
	rules.minimum_deliveries = schedule.size()
	rules.star_scores = Vector3i(1, 2, 3)
	rules.plate_stock = plate_stock
	rules.auto_plates = auto_plates
	if not rules.validation_error().is_empty():
		world.free()
		return null
	world.level_rules = rules
	var station_root := world.get_node("World/Stations")
	var replaced := 0
	for node in station_root.get_children():
		if node is Station and node.station_id in replace_stations:
			var replacement := replacement_counter.instantiate() as Station
			if replacement == null:
				world.free()
				return null
			replacement.transform = node.transform
			replacement.station_id = node.station_id
			var old_name: StringName = node.name
			var old_index: int = node.get_index()
			station_root.remove_child(node)
			node.free()
			station_root.add_child(replacement)
			replacement.name = old_name
			station_root.move_child(replacement, old_index)
			replaced += 1
	if replaced != replace_stations.size():
		world.free()
		return null
	# Never supply fabricated state IDs: validate symbolic item and actual counter.
	for slot_id in initial_items:
		var station: Station
		for node in station_root.get_children():
			if node is Station and node.station_id == slot_id:
				station = node
				break
		if station == null or station.kind != State.Kind.COUNTER or not State.Item.has(initial_items[slot_id]):
			world.free()
			return null
	return world

func seed(world: Kitchen) -> void:
	for slot_id in initial_items:
		var item := int(State.Item[initial_items[slot_id]]) as State.Item
		world.state.place_item(world.state.slots[slot_id], item)
	world.refresh_world()
