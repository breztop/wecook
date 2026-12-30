extends Resource
## Restaurant policy only: which canonical dishes to offer and what equipment costs.
## No ingredients, transitions, assembly formulas, or cooking timers.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const I := State.Item
const K := State.Kind
const FAMILIES = ["汉堡", "卷饼", "沙拉", "披萨", "海鲜", "日式料理", "甜点", "意面", "油炸", "蒸饺", "包子"]
const FAMILY_EN = ["Burgers", "Wraps", "Salads", "Pizza", "Seafood", "Japanese", "Desserts", "Pasta", "Fried food", "Dumplings", "Steam buns"]
const DISH_IDS = [
	[I.BURGER_DISH, I.CHEESEBURGER_DISH, I.GREEN_BURGER_DISH, I.GARDEN_BURGER_DISH],
	[I.BEEF_WRAP_DISH, I.MUSHROOM_WRAP_DISH, I.CHICKEN_WRAP_DISH],
	[I.SALAD_DISH, I.TOMATO_SALAD_DISH, I.GARDEN_SALAD_DISH],
	[I.PIZZA_DISH, I.SALAMI_PIZZA_DISH, I.CHICKEN_PIZZA_DISH],
	[I.STEAMED_FISH_DISH, I.STEAMED_CRAB_DISH, I.STEAMED_LOBSTER_DISH, I.CLAM_SOUP_DISH, I.GARLIC_SCALLOPS_DISH, I.GRILLED_SQUID_DISH],
	[I.FISH_PLATE, I.SHRIMP_PLATE, I.FISH_ROLL, I.CUCUMBER_ROLL, I.DELUXE_ROLL_DISH, I.SHRIMP_SUSHI_DISH],
	[I.PANCAKE_DISH, I.COCOA_PANCAKE_DISH, I.HONEY_CAKE_DISH, I.COCOA_CAKE_DISH, I.CARROT_CAKE_DISH],
	[I.TOMATO_PASTA_DISH, I.BEEF_PASTA_DISH, I.MUSHROOM_PASTA_DISH, I.SEAFOOD_PASTA_DISH],
	[I.FRIES_DISH, I.NUGGETS_DISH, I.COMBO_DISH],
	[I.BEEF_DUMPLINGS_DISH, I.CARROT_DUMPLINGS_DISH, I.SHRIMP_DUMPLINGS_DISH],
	[I.MANTOU_DISH, I.PORK_BAO_DISH, I.GREEN_BAO_DISH, I.BEEF_CARROT_BAO_DISH, I.SHRIMP_BAO_DISH, I.SCALLION_ROLL_DISH]
]
# UI/economy machine keys map to the same station kinds as campaign kitchens.
const KINDS = {
	"board": K.PREP, "grill": K.PAN, "stove": K.RANGE, "fryer": K.FRYER,
	"oven": K.OVEN, "mixer": K.MIXER, "tray": K.PIZZA_TRAY, "steam": K.STEAM,
	"griddle": K.GRIDDLE, "soup": K.SOUP, "seafood_grill": K.SEAFOOD_GRILL,
	"rinse": K.RINSE, "bao_mix": K.BAO_MIX, "bao_proof": K.BAO_PROOF,
	"bao_roll": K.BAO_ROLL, "bao_form": K.BAO_FORM,
	"counter": K.COUNTER, "rack": K.PLATES, "sink": K.SINK, "trash": K.TRASH,
	"pass": K.COUNTER, "cold": K.COUNTER, "return": K.RETURNS, "washer": K.SINK,
}
const MACHINES = {
	"board": ["Chopping board", "BOARD_CHOP", 15], "mixer": ["Mixer", "MIXER", 28],
	"oven": ["Oven", "OVEN", 35], "fryer": ["Fryer", "FRYER", 32],
	"stove": ["Range", "STOVE", 25], "tray": ["Pizza tray", "COUNTER", 18],
	"steam": ["Steam", "COUNTER", 28], "griddle": ["Griddle", "GRILL", 28],
	"soup": ["Soup pot", "STOVE", 25], "seafood_grill": ["Grill", "GRILL", 25],
	"rinse": ["Rinse", "SINK", 20], "bao_mix": ["Mix", "COUNTER", 28],
	"bao_proof": ["Proofing", "COUNTER", 25], "bao_roll": ["Roll", "COUNTER", 20],
	"bao_form": ["Form", "COUNTER", 20],
	"belt": ["传送带", "CONVEYOR_STRAIGHT", 8], "left": ["左转带", "CONVEYOR_TURN_L", 8],
	"right": ["右转带", "CONVEYOR_TURN_R", 8], "drop": ["投放器", "CONVEYOR_DROPPER", 10],
	"grab": ["抓取臂", "GRABBER", 20], "split": ["分流器", "SPLITTER", 22],
	"combine": ["组合器", "COMBINER", 30], "portion": ["分料器", "PORTIONER", 18],
	"cold": ["冷柜", "FREEZER", 24], "research": ["研究台", "CABINET", 20],
	"cleaner": ["清扫站", "CLEANER", 25], "decor": ["花艺", "PLANT_A", 12],
	"wall": ["隔墙", "WALL_LOW", 0], "chair": ["餐椅", "CHAIR", 6],
	"window": ["窗口", "WINDOW_FRAME", 0], "pass": ["双格餐台", "SERVING_COUNTER", 20],
	"return": ["收盘台", "PLATE_RETURN", 16], "door": ["门廊", "DOORFRAME", 0]
}
const AUTO = ["grab", "belt", "left", "right", "split", "combine", "portion", "drop"]
const UPGRADES = {"grab": 2, "split": 3, "combine": 3, "portion": 3, "cold": 3, "washer": 3}
