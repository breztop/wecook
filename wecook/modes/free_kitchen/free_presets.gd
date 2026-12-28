extends RefCounted
## Fixed station grid, selectable workbench theme. Resource paths are all explicit
## to allow the normal dependency scanner to collect them; no new GLB textures.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Recipe := State.Recipe
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const CRATE := preload("res://kitchen/components/crate.tscn")
const BOARD := preload("res://kitchen/components/board.tscn")
const BENCH := preload("res://kitchen/components/counter.tscn")
const RANGE := preload("res://kitchen/components/range.tscn")
const PAN := preload("res://kitchen/components/pan.tscn")
const FRYER := preload("res://kitchen/components/fryer.tscn")
const PLATES := preload("res://kitchen/components/plates.tscn")
const PASS := preload("res://kitchen/components/pass.tscn")
const BIN := preload("res://kitchen/components/bin.tscn")
const CATCH := preload("res://kitchen/components/seafood_catch.tscn")
const RINSE := preload("res://kitchen/components/seafood_floor_rinse.tscn")
const STEAM := preload("res://kitchen/components/seafood_floor_steam.tscn")
const SOUP := preload("res://kitchen/components/seafood_floor_soup.tscn")
const GRILL := preload("res://kitchen/components/seafood_floor_grill.tscn")

const IDS := [&"fresh", &"bistro", &"seafood"]
const TITLES := {&"fresh": "寿司与沙拉", &"bistro": "西式餐坊", &"seafood": "海鲜料理"}
const EN_TITLES := {&"fresh": "Sushi & Salad", &"bistro": "Bistro", &"seafood": "Seafood"}
const RECIPES := {
	&"fresh": [preload("res://levels/level_01/level_01.tres"), preload("res://levels/level_02/level_02.tres"), preload("res://levels/level_03/level_03.tres"), preload("res://levels/level_06/level_06.tres"), preload("res://levels/level_22/level_22.tres")],
	&"bistro": [preload("res://levels/level_07/level_07.tres"), preload("res://levels/level_30/level_30.tres")],
	&"seafood": [preload("res://levels/level_21/level_21.tres"), preload("res://levels/level_23/level_23.tres")],
}

const STOCKS := {
	&"fresh": [State.Item.FISH, State.Item.SHRIMP, State.Item.CUCUMBER, State.Item.RICE, State.Item.NORI, State.Item.TOMATO, State.Item.LETTUCE],
	&"bistro": [State.Item.PASTA, State.Item.TOMATO, State.Item.BEEF, State.Item.MUSHROOM, State.Item.FISH, State.Item.SHRIMP, State.Item.POTATO, State.Item.CHICKEN],
	&"seafood": [State.Item.DIRTY_CRAB, State.Item.DIRTY_LOBSTER, State.Item.DIRTY_CLAM, State.Item.SQUID_RAW, State.Item.SCALLOP_RAW],
}

const TYPES := {
	"crate": CRATE, "catch": CATCH, "board": BOARD, "counter": BENCH,
	"range": RANGE, "pan": PAN, "fryer": FRYER, "plates": PLATES, "pass": PASS,
	"bin": BIN, "rinse": RINSE, "steam": STEAM, "soup": SOUP, "grill": GRILL,
}
const TYPES_ZH := {"board":"砧板","counter":"操作台","range":"煮锅","pan":"平底锅","fryer":"油炸锅","plates":"餐具架","pass":"出餐台","bin":"垃圾桶","rinse":"清洗池","steam":"蒸笼","soup":"汤锅","grill":"烧烤架"}
const TYPES_EN := {"board":"Board","counter":"Counter","range":"Range","pan":"Pan","fryer":"Fryer","plates":"Plates","pass":"Pass","bin":"Bin","rinse":"Rinse","steam":"Steamer","soup":"Soup pot","grill":"Grill"}
const LIVE := [State.Item.DIRTY_CRAB, State.Item.DIRTY_LOBSTER, State.Item.DIRTY_CLAM]

# Each entry specifies the original recipe's minimum required ingredient and equipment IDs.
const REQUIREMENTS := {
	Recipe.FISH: [[State.Item.FISH], ["board"]],
	Recipe.SHRIMP: [[State.Item.SHRIMP], ["board"]],
	Recipe.FISH_ROLL: [[State.Item.FISH, State.Item.RICE, State.Item.NORI], ["board","range"]],
	Recipe.CUCUMBER_ROLL: [[State.Item.CUCUMBER, State.Item.RICE, State.Item.NORI], ["board","range"]],
	Recipe.SALAD: [[State.Item.LETTUCE], ["board"]],
	Recipe.TOMATO_SALAD: [[State.Item.LETTUCE, State.Item.TOMATO], ["board"]],
	Recipe.GARDEN_SALAD: [[State.Item.LETTUCE, State.Item.TOMATO, State.Item.CUCUMBER], ["board"]],
	Recipe.FISH | Recipe.CUCUMBER | Recipe.RICE | Recipe.NORI: [[State.Item.FISH, State.Item.CUCUMBER, State.Item.RICE, State.Item.NORI], ["board","range"]],
	Recipe.SHRIMP_SUSHI: [[State.Item.SHRIMP, State.Item.RICE], ["board","range"]],
	Recipe.FRIES: [[State.Item.POTATO], ["board","fryer"]],
	Recipe.NUGGETS: [[State.Item.CHICKEN], ["board","fryer"]],
	Recipe.COMBO: [[State.Item.POTATO, State.Item.CHICKEN], ["board","fryer"]],
	Recipe.TOMATO_PASTA: [[State.Item.PASTA, State.Item.TOMATO], ["board","range","pan","counter"]],
	Recipe.BEEF_PASTA: [[State.Item.PASTA, State.Item.BEEF], ["board","range","pan","counter"]],
	Recipe.MUSHROOM_PASTA: [[State.Item.PASTA, State.Item.MUSHROOM], ["board","range","pan","counter"]],
	Recipe.SEAFOOD_PASTA: [[State.Item.PASTA, State.Item.FISH, State.Item.SHRIMP], ["board","range","pan","counter"]],
	Recipe.STEAMED_CRAB: [[State.Item.DIRTY_CRAB], ["board","rinse","steam","catch"]],
	Recipe.STEAMED_LOBSTER: [[State.Item.DIRTY_LOBSTER], ["rinse","steam","catch"]],
	Recipe.CLAM_SOUP: [[State.Item.DIRTY_CLAM], ["rinse","soup","catch"]],
	Recipe.GARLIC_SCALLOPS: [[State.Item.SCALLOP_RAW], ["grill"]],
	Recipe.GRILLED_SQUID: [[State.Item.SQUID_RAW], ["board","grill"]],
}

static func all_stocks() -> Array:
	var result := []
	for values in STOCKS.values():
		for item in values:
			if item not in result:
				result.append(item)
	return result


static func validate(layout: Variant) -> String:
	var error := Layout.structure_error(layout, TYPES, all_stocks())
	if not error.is_empty():
		return error
	for r in layout:
		if r.type == "catch" and int(r.stock) not in LIVE or r.type == "crate" and int(r.stock) in LIVE:
			return "Live seafood must use a catch station"
	return ""


static func cooking_error(layout: Array) -> String:
	var error := validate(layout)
	if not error.is_empty():
		return error
	error = Layout.reachable_error(layout)
	if not error.is_empty():
		return error
	if available_recipes(layout).is_empty():
		return "Add plates, pass, ingredients and matching appliances"
	return ""


static func available_recipes(layout: Array) -> Array[State.Recipe]:
	var stocks := []
	var types := []
	for r in layout:
		stocks.append(int(r.stock))
		types.append(r.type)
	var result: Array[State.Recipe] = []
	if "plates" not in types or "pass" not in types:
		return result
	var seen := {}
	for resources in RECIPES.values():
		for baseline in resources:
			for recipe in baseline.recipes:
				var mask: int = recipe.components
				if seen.has(mask) or not REQUIREMENTS.has(mask):
					continue
				var needed: Array = REQUIREMENTS[mask]
				var valid := true
				for item in needed[0]:
					valid = valid and item in stocks
				for kind in needed[1]:
					valid = valid and kind in types
				# Ensure a bench or a second prep surface for assembling multi-item recipes.
				if needed[0].size() > 1 and "counter" not in types and types.count("board") < 2:
					valid = false
				if valid:
					seen[mask] = true
					result.append(recipe)
	return result


static func rules_for(preset: StringName, layout: Array = []) -> State.Rules:
	var rules := State.Rules.new()
	rules.duo = null
	rules.plate_stock = 0
	rules.auto_plates = true
	rules.minimum_deliveries = 1
	rules.star_scores = Vector3i(1, 2, 3)
	var valid_recipes := available_recipes(layout) if not layout.is_empty() else available_recipes(default_layout(preset))
	# Draft editor displays an empty kitchen even before it can cook a dish.
	# The placeholder canonical rule only keeps the underlying preview valid.
	if valid_recipes.is_empty():
		valid_recipes = available_recipes(default_layout(preset))
	for recipe in valid_recipes:
		rules.order_schedule.append(Vector2i(0, rules.recipes.size()))
		rules.recipes.append(recipe)
	return rules


static func default_layout(preset: StringName) -> Array:
	var result := []
	var stocks: Array = STOCKS[preset]
	for i in stocks.size():
		var item: State.Item = stocks[i]
		result.append(Layout.record("stock_%d" % item, "catch" if item in LIVE else "crate", item, Vector2i(i, 0)))
	for row in [["board_1","board",1,3],["board_2","board",2,3],["bench_1","counter",3,3],
			   ["bench_2","counter",7,3],["bench_3","counter",8,3],["bench_4","counter",9,3],
			   ["plates","plates",9,7],["pass","pass",10,7],["bin","bin",0,7]]:
		# South-edge pass: rotate the root by 180° so local +Z faces the kitchen interior.
		var turn := 2 if row[1] == "pass" else 0
		result.append(Layout.record(row[0],row[1],0,Vector2i(row[2],row[3]),turn))
	var appliances: Array = []
	match preset:
		&"fresh":
			appliances = [["range_1","range",1,7],["range_2","range",2,7],["bench_5","counter",8,7]]
		&"bistro":
			appliances = [["range_1","range",1,7],["pan_1","pan",2,7],["pan_2","pan",3,7],["fryer","fryer",4,7]]
		&"seafood":
			appliances = [["rinse","rinse",7,0],["steam","steam",1,7],["soup","soup",2,7],["grill","grill",3,7]]
	for row in appliances:
		result.append(Layout.record(row[0],row[1],0,Vector2i(row[2],row[3])))
	return result


static func spawn_station(root: Node3D, r: Dictionary) -> StaticBody3D:
	var station: StaticBody3D = TYPES[r.type].instantiate()
	station.name = r.id
	station.set("station_id", StringName(r.id))
	# Floor fixtures share the exact units used in campaign seafood kitchens.
	# The labels used by the former compact variants belong to the station.
	match r.type:
		"rinse": station.set("station_label", "Rinse seafood")
		"steam": station.set("station_label", "Steam")
		"soup": station.set("station_label", "Soup kettle")
		"grill": station.set("station_label", "Seafood grill")
	if int(r.stock) != State.Item.EMPTY:
		station.set("crate_item", int(r.stock))
		station.set("station_label", State.ITEM_NAMES[int(r.stock)])
	station.position = Layout.point(Layout.cell_of(r))
	station.rotation.y = int(r.turn) * PI * 0.5
	root.add_child(station)
	return station


static func populate(root: Node3D, layout: Array) -> void:
	for r in layout:
		spawn_station(root, r)
