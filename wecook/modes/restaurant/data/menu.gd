extends Resource
const Book = preload("kitchen_book.gd")

static var PRICES = {"burger": 10, "deluxe": 15}
static var RECIPES = {
	"bun+meat": "stack",
	"cheese+stack": "melt",
	"plate+stack": "burger",
	"melt+plate": "deluxe",
	"burger+cheese": "deluxe"
}
static var ITEMS = {
	"raw": ["生肉", "ING_CHUNK_BEEF_RAW"],
	"meat": ["熟肉", "ING_CHUNK_BEEF_COOK"],
	"burnt": ["焦肉", "ING_CHUNK_BEEF_BURN"],
	"bun": ["面包", "RAW_BUN"],
	"cheese": ["芝士", "RAW_CHEESE"],
	"plate": ["净盘", "PLATE"],
	"dirty": ["脏盘", "PLATE_DIRTY"],
	"stack": ["汉堡胚", "BURGER_ASSEMBLY_1"],
	"melt": ["芝士胚", "BURGER_ASSEMBLY_2"],
	"burger": ["汉堡", "DISH_BURGER_BASIC_BURGER"],
	"deluxe": ["芝士汉堡", "DISH_BURGER_CHEESEBURGER"]
}
static var MACHINES = {
	"raw": ["肉箱", "CRATE"],
	"bun": ["面包箱", "CRATE"],
	"cheese": ["芝士箱", "CRATE"],
	"counter": ["备餐台", "COUNTER"],
	"grill": ["烤架", "GRILL"],
	"rack": ["盘架", "COUNTER"],
	"sink": ["水槽", "SINK"],
	"trash": ["垃圾桶", "TRASH"],
	"washer": ["洗碗机", "DISHWASHER"],
	"table": ["餐桌", "TABLE_ROUND"]
}
static var SHOP = {"counter": 15, "grill": 25, "plates": 20, "washer": 40}
const COOK = 4.0
const BURN = 6.0
const WASH = 3.0
const AUTO = 2.0
const COUNTS = [[4, 6, 8], [6, 9, 12]]
const INTERVAL = [25, 20, 16]
const PATIENCE = [90, 80, 70]

static var processes = {
	"oven": {"base": "crust"}, "sink": {"dirty": "plate"}, "washer": {"dirty": "plate"}
}
static var sources = ["bun", "cheese", "starter", "sweet"]
static var origins = {
	"crust": ["oven", "base"], "medium_meat": ["grill", "raw"], "well_meat": ["grill", "raw"]
}
static var components = {}
static var parts = {}
static var plated = {}


static func _static_init():
	MACHINES.merge({"starter": ["前菜台", "CABINET"], "sweet": ["甜品台", "CABINET"]})
	ITEMS.merge(
		{
			"starter": ["迷你沙拉", "SALAD_GREEN"],
			"sweet": ["小蛋糕", "CAKE_SLICE"],
			"base": ["揉好面团", "ING_DOUGH_DOUGH_CUT"],
			"crust": ["烤饼底", "ING_DOUGH_DOUGH_COOK"],
			"medium_meat": ["五分熟", "ING_CHUNK_BEEF_COOK"],
			"well_meat": ["全熟", "ING_CHUNK_BEEF_COOK"],
			"juice": ["果汁", "CUP_JUICE"]
		}
	)
	for kind in Book.MACHINES:
		var spec = Book.MACHINES[kind]
		MACHINES[kind] = spec.slice(0, 2)
		if spec[2] > 0:
			SHOP[kind] = spec[2]
	SHOP.table = 22
	for spec in Book.SUPPLIES:
		var key = spec[0]
		sources.append(key)
		MACHINES[key] = [spec[1] + "箱", "CRATE"]
		ITEMS[key] = [spec[1], "ING_" + spec[2] + "_RAW"]
		for edge in spec.slice(3):
			processes.get_or_add(edge[0], {})[key] = edge[1]
			origins[edge[1]] = [edge[0], key]
			ITEMS[edge[1]] = [
				edge[2], "ING_" + spec[2] + ("_CUT" if edge[0] in ["board", "mixer"] else "_COOK")
			]
	for row in Book.DISHES:
		var id = row[0]
		var list = Array(row[3].split(" "))
		components[id] = list
		ITEMS[id] = [row[1], row[2]]
		PRICES.get_or_add(id, 10 + list.size() * 3)
		plated[signature(list)] = id
		# Register each viable partial assembly, including alternative orders.
		for mask in range(1, 1 << list.size()):
			var subset = []
			for i in list.size():
				if mask & (1 << i):
					subset.append(list[i])
			if subset.size() < 2:
				continue
			var sig = signature(subset)
			var key = {"bun+meat": "stack", "bun+cheese+meat": "melt"}.get(sig, sig)
			parts[key] = subset
			var labels = []
			for part in subset:
				labels.append(ITEMS[part][0])
			ITEMS.get_or_add(key, ["+".join(labels), ITEMS[subset[0]][1]])
	for a in parts:
		for b in parts[a]:
			var other = parts[a].duplicate()
			other.erase(b)
			var left = signature(other)
			left = {"bun+meat": "stack", "bun+cheese+meat": "melt"}.get(left, left)
			RECIPES[signature([left, b])] = a
	for sig in plated:
		var key = {"bun+meat": "stack", "bun+cheese+meat": "melt"}.get(sig, sig)
		RECIPES[signature([key, "plate"])] = plated[sig]


static func signature(list: Array) -> String:
	var copy = list.duplicate()
	copy.sort()
	return "+".join(copy)


static func family(index: int) -> Array:
	var ids = []
	for row in Book.DISHES.slice(index * 5, index * 5 + 5):
		ids.append(row[0])
	return ids


static func required(index: int) -> Array:
	var keys = []
	for dish in family(index):
		for part in components[dish]:
			var key = part
			while origins.has(key):
				var machine = origins[key][0]
				if not keys.has(machine):
					keys.append(machine)
				key = origins[key][1]
			if not keys.has(key):
				keys.append(key)
	return keys


static func guide(id: String) -> String:
	var text = []
	for ingredient in components[id]:
		var key = ingredient
		var route = []
		while origins.has(key):
			route.push_front(MACHINES[origins[key][0]][0])
			key = origins[key][1]
		route.push_front(ITEMS[key][0])
		if ingredient in ["medium_meat", "well_meat"]:
			route.append(ITEMS[ingredient][0])
		text.append("→".join(route.map(func(part): return TranslationServer.translate(part))))
	return " + ".join(text)
