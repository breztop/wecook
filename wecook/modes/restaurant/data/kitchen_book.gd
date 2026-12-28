extends Resource
# Each course has five sales. A row lists its key, title, plated model and the
# ingredients after processing. The plate can be added once a dish is complete.
const FAMILIES = ["汉堡", "牛排", "沙拉", "披萨", "海鲜", "浓汤", "早餐", "意面"]
const DISHES = [
	["burger", "汉堡", "DISH_BURGER_BASIC_BURGER", "meat bun"],
	["deluxe", "芝士汉堡", "DISH_BURGER_CHEESEBURGER", "meat bun cheese"],
	["green", "生菜芝士堡", "DISH_BURGER_CHEESEBURGER_LETTUCE", "meat bun cheese leaf"],
	["full", "招牌汉堡", "DISH_BURGER_COMPLETE_BURGER", "meat bun cheese leaf tomato"],
	["double", "菠萝双层堡", "DISH_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER", "meat meat bun pineapple"],
	["rare", "嫩煎牛排", "PLATED_BEEF_COOK", "meat"],
	["medium", "五分牛排", "PLATED_BEEF_COOK", "medium_meat"],
	["well", "全熟牛排", "PLATED_BEEF_COOK", "well_meat"],
	["pepper", "洋葱牛排", "PLATED_BEEF_COOK", "medium_meat onion"],
	["steakfries", "牛排薯条", "PLATED_BEEF_COOK", "well_meat fries"],
	["simple", "生菜沙拉", "DISH_SALAD_LETTUCE_SALAD", "leaf"],
	["red", "番茄沙拉", "DISH_SALAD_LETTUCE_TOMATO_SALAD", "leaf tomato"],
	["crisp", "黄瓜沙拉", "DISH_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD", "leaf tomato cucumber"],
	[
		"garden",
		"田园沙拉",
		"DISH_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD",
		"leaf tomato cucumber onion"
	],
	["purple", "洋葱沙拉", "DISH_SALAD_LETTUCE_CUCUMBER_ONION_SALAD", "leaf cucumber onion"],
	["margherita", "番茄披萨", "DISH_PIZZA_MARGHERITA_PIZZA", "crust tomato cheese"],
	["olivepizza", "橄榄披萨", "DISH_PIZZA_OLIVE_PIZZA", "crust tomato cheese olives"],
	["pepizza", "香肠披萨", "DISH_PIZZA_PEPPERONI_PIZZA", "crust tomato cheese salami"],
	["chpizza", "鸡肉披萨", "DISH_PIZZA_CHICKEN_PIZZA", "crust tomato cheese chicken"],
	["mupizza", "蘑菇披萨", "DISH_V_MUSHROOM_PIZZA", "crust tomato cheese mushroom"],
	["fish", "煎鱼", "FISH_PLATE", "seared"],
	["chips", "炸鱼薯条", "FISH_CHIPS", "friedfish fries"],
	["gold", "炸鱼", "DISH_V_FRIED_FISH", "friedfish"],
	["steamfish", "清蒸鱼", "DISH_STEAM_STEAMED_FISH", "steamed"],
	["surf", "海鲜双拼", "DISH_HOTPOT_DOUBLE_SHRIMP_HOT_POT", "prawn prawn"],
	["bisque", "番茄浓汤", "SOUP_TOMATO", "soup"],
	["french", "洋葱汤", "SOUP_ONION", "onionsoup"],
	["forest", "蘑菇浓汤", "SOUP_MUSHROOM", "mushsoup"],
	["broth", "牛肉汤", "SOUP_STEAK", "beefsoup"],
	["country", "田园浓汤", "DISH_SOUP_ONION_POTATO_CARROT_SOUP", "onionsoup fries carrot"],
	["bacon", "培根煎蛋", "DISH_BREAKFAST_BACON_EGG_BREAKFAST", "egg bacon"],
	["sausage", "香肠早餐", "DISH_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST", "egg bacon sausage"],
	["beans", "焗豆香肠", "DISH_BREAKFAST_BEANS_SAUSAGE_BREAKFAST", "beans sausage"],
	["brunch", "焗豆煎蛋", "DISH_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST", "beans sausage egg"],
	["big", "丰盛早餐", "DISH_BREAKFAST_COMPLETE_BREAKFAST", "egg bacon sausage beans"],
	["pomodoro", "番茄意面", "DISH_PASTA_TOMATO_PASTA", "pasta tomato"],
	["ragu", "牛肉意面", "DISH_PASTA_BEEF_PASTA", "pasta meat"],
	["fungi", "蘑菇意面", "DISH_PASTA_MUSHROOM_PASTA", "pasta mushroom"],
	["mare", "海鲜意面", "DISH_PASTA_SEAFOOD_PASTA", "pasta prawn"],
	["coast", "鲜虾鱼排面", "DISH_V_FISH_AND_PRAWN_PASTA", "pasta prawn seared"]
]
# raw key, title, GLB stem, then processing edges from that ingredient
const SUPPLIES = [
	["raw", "生肉", "CHUNK_BEEF", ["grill", "meat", "熟肉"], ["stove", "beefsoup", "牛肉汤底"]],
	["lettuce", "生菜", "LEAF_LETTUCE", ["board", "leaf", "生菜丝"]],
	["redfruit", "番茄", "BULB_TOMATO", ["board", "tomato", "番茄片"], ["stove", "soup", "番茄汤底"]],
	["bulb", "洋葱", "BULB_ONION", ["board", "onion", "洋葱丝"], ["stove", "onionsoup", "洋葱汤底"]],
	["greenfruit", "黄瓜", "SWEEP_CUCUMBER", ["board", "cucumber", "黄瓜片"]],
	["tropical", "菠萝", "COMPOUND_PINEAPPLE", ["board", "pineapple", "菠萝片"]],
	["root", "胡萝卜", "SWEEP_CARROT", ["board", "carrot", "胡萝卜丁"]],
	["potato", "土豆", "BULB_POTATO", ["fryer", "fries", "薯条"]],
	["dough", "面团", "DOUGH_DOUGH", ["mixer", "base", "揉好面团"]],
	["olive", "橄榄", "BULB_OLIVES", ["board", "olives", "橄榄片"]],
	["pepperoni", "腊肠", "SWEEP_PEPPERONI", ["board", "salami", "腊肠片"]],
	["hen", "鸡肉", "CHUNK_CHICKEN", ["grill", "chicken", "煎鸡肉"]],
	["cap", "蘑菇", "COMPOUND_MUSHROOM", ["board", "mushroom", "蘑菇片"], ["stove", "mushsoup", "蘑菇汤底"]],
	[
		"catch",
		"鲜鱼",
		"SWEEP_FISH",
		["grill", "seared", "鱼排"],
		["fryer", "friedfish", "炸鱼块"],
		["stove", "steamed", "蒸鱼"]
	],
	["shrimp", "鲜虾", "SWEEP_SHRIMP", ["stove", "prawn", "熟虾"]],
	["shell", "鸡蛋", "BULB_EGG", ["grill", "egg", "煎蛋"]],
	["rashers", "生培根", "SHEET_BACON", ["grill", "bacon", "煎培根"]],
	["link", "生香肠", "SWEEP_SAUSAGE", ["grill", "sausage", "煎香肠"]],
	["bean", "豆子", "GRAIN_BEANS", ["oven", "beans", "焗豆"]],
	["noodles", "干意面", "DOUGH_PASTA", ["stove", "pasta", "熟意面"]]
]
const MACHINES = {
	"board": ["砧板", "BOARD_CHOP", 15],
	"mixer": ["揉面机", "MIXER", 28],
	"oven": ["烤箱", "OVEN", 35],
	"fryer": ["炸锅", "FRYER", 32],
	"stove": ["汤锅", "STOVE", 25],
	"belt": ["传送带", "CONVEYOR_STRAIGHT", 8],
	"left": ["左转带", "CONVEYOR_TURN_L", 8],
	"right": ["右转带", "CONVEYOR_TURN_R", 8],
	"drop": ["投放器", "CONVEYOR_DROPPER", 10],
	"grab": ["抓取臂", "GRABBER", 20],
	"split": ["分流器", "SPLITTER", 22],
	"combine": ["组合器", "COMBINER", 30],
	"portion": ["分料器", "PORTIONER", 18],
	"cold": ["冷柜", "FREEZER", 24],
	"drink": ["饮料机", "DRINK_MACHINE", 18],
	"research": ["研究台", "CABINET", 20],
	"cleaner": ["清扫站", "SHELF", 25],
	"decor": ["花艺", "PLANT_A", 12],
	"wall": ["隔墙", "WALL_LOW", 0],
	"chair": ["餐椅", "CHAIR", 6],
	"window": ["窗口", "WINDOW_FRAME", 0],
	"pass": ["双格餐台", "SERVING_COUNTER", 20],
	"return": ["收盘台", "PLATE_RETURN", 16],
	"door": ["门廊", "DOORFRAME", 0]
}
const AUTO = ["grab", "belt", "left", "right", "split", "combine", "portion", "drop"]
const UPGRADES = {
	"grab": 2, "split": 3, "combine": 3, "portion": 3, "cold": 3, "drink": 3, "washer": 3
}
const TIMES = {
	"board": 1.5,
	"grill": 4.0,
	"oven": 5.0,
	"mixer": 2.0,
	"fryer": 3.0,
	"stove": 4.0,
	"washer": 2.0,
	"sink": 3.0
}
