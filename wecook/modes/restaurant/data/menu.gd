extends Resource
## Read-only restaurant projection of the canonical cookbook and Item IDs.
const Book = preload("kitchen_book.gd")
const State := Book.State
const I := State.Item
const K := State.Kind
const Graph := preload("res://cookbook/cooking_catalog.gd")
# Preserve existing storage/room keys where their canonical food is unchanged.
const ALIASES = {I.EMPTY:"", I.BEEF:"raw", I.HOT_BEEF:"meat", I.BURGER_DISH:"burger",
	I.CHEESEBURGER_DISH:"deluxe", I.GREEN_BURGER_DISH:"green", I.GARDEN_BURGER_DISH:"full",
	I.DIRTY_PLATES:"dirty", I.BUN:"bun", I.CHEESE:"cheese", I.LETTUCE:"lettuce",
	I.TOMATO:"redfruit", I.CUCUMBER:"greenfruit", I.CARROT:"root", I.CHICKEN:"hen",
	I.MUSHROOM:"cap", I.FISH:"catch", I.EGG:"shell", I.SAUSAGE:"link", I.PASTA:"noodles"}
static var ITEMS := {}
static var PRICES := {}
static var sources := []
static var MACHINES = {
	"counter":["备餐台","COUNTER"], "grill":["Pan","GRILL"], "rack":["盘架","COUNTER"],
	"sink":["水槽","SINK"], "trash":["垃圾桶","TRASH"], "washer":["洗碗机","DISHWASHER"],
	"table":["餐桌","TABLE_ROUND"]
}
static var SHOP = {"counter":15, "grill":25, "plates":20, "sink":28, "washer":40, "table":22}
static var _graph: Graph
static var _rules := {}
static var _required := {}


static func _static_init():
	for id in range(1, State.ITEM_NAMES.size()):
		ITEMS[key(id)] = [State.ITEM_NAMES[id], id]
	for raw in State.RAW:
		if raw == I.BAO_KNEADED:
			break
		var name := key(raw)
		sources.append(name)
		MACHINES[name] = [State.ITEM_NAMES[raw], "CATCH" if State.RINSE_MAP.has(raw) else "CRATE"]
	for kind in Book.MACHINES:
		var spec = Book.MACHINES[kind]
		MACHINES[kind] = spec.slice(0, 2)
		if spec[2] > 0:
			SHOP[kind] = spec[2]
	for group in Book.DISH_IDS:
		for id in group:
			PRICES[key(id)] = 13
	PRICES.burger = 10
	PRICES.deluxe = 15


static func key(id: int) -> String:
	return ALIASES.get(id, str(State.Item.keys()[id]).to_lower())


static func item_id(name: String) -> State.Item:
	return ITEMS.get(name,[null,I.EMPTY])[1]


static func family(index: int) -> Array:
	return Book.DISH_IDS[clampi(index,0,Book.DISH_IDS.size()-1)].map(func(id): return key(id))


static func graph() -> Graph:
	if _graph == null:
		_graph = Graph.new()
	return _graph


static func rules(index: int) -> State.Rules:
	if not _rules.has(index):
		var result := State.Rules.new()
		for recipe in graph().rules.recipes:
			if State.PLATE_MASK.find_key(recipe.components) in Book.DISH_IDS[index]:
				result.recipes.append(recipe)
		_rules[index] = result
	return _rules[index]


static func required(index: int) -> Array:
	if not _required.has(index):
		_required[index] = required_for(Book.DISH_IDS[index])
	return _required[index].duplicate()


static func required_for(dishes: Array) -> Array:
	var keys := []
	for id in dishes:
		for step in graph().plan(id):
			var machine
			if step.verb == "Take":
				machine = {I.PLATE:"rack",I.POT:"stove",I.SKILLET:"grill",I.BOWL:"mixer",I.TRAY_0:"tray"}.get(step.out, key(step.out))
			elif step.verb == "Wrap & shape" or step.verb == "Shape":
				machine = "bao_form"
			elif step.verb == "Combine filling":
				machine = "bao_mix"
			else:
				machine = Book.KINDS.find_key(step.get("kind",-1))
			if machine != null and machine != "rack" and not machine in keys:
				keys.append(machine)
	return keys


# Programmable grabbers offer the ingredients, intermediates and plated foods
# in the same canonical recipe graph; not a separate burger-centric list.
static func filter_choices(s: Dictionary) -> Array[String]:
	var choices: Array[String] = ["","plate","dirty"]
	for dish in family(s.family):
		for step in graph().plan(item_id(dish)):
			var name := key(step.out)
			if ITEMS.has(name) and not choices.has(name):
				choices.append(name)
		if not choices.has(dish): choices.append(dish)
	return choices


static func guide(id: String) -> String:
	var steps := PackedStringArray()
	for step in graph().plan(item_id(id)):
		if step.verb == "Take" and step.out in [I.PLATE,I.POT,I.SKILLET,I.BOWL,I.TRAY_0]:
			continue
		steps.append(TranslationServer.translate(step.verb) + " " + graph().name_of(step.out))
	return " → ".join(steps)
