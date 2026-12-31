extends Resource
const Seed := preload("res://modes/restaurant/data/restaurant_seed.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")
const REPEAT = {"grant": "社区补贴 · 领取 50 金币", "spares": "餐具赞助 · 获赠两只净盘", "stars": "口碑回暖 · 增加 1 点信誉"}
const EVENTS = {
	"rush": "午市加席 · 每天多接待两人，单价 +3",
	"oven": "火力提升 · 加工速度 +25%",
	"calm": "舒心服务 · 等餐耐心 +25%",
	"tips": "美食专栏 · 每单 +4，耐心 -10 秒",
	"regular": "熟客卡 · 每天第一单额外 +18",
	"clean": "保洁合同 · 无污渍，每天收取 5 金币",
	"credit": "开店补助 · 立即获得 65 金币"
}
const QUICK = ["counter", "decor"]
# A timed restaurant chooses one temporary policy for tomorrow, rather than
# accumulating permanent upgrades every day until all the choices disappear.
const DAILY = {
	"day_rush": "旺场 · 多接两人，每单 +3，耐心 -10秒",
	"day_comfort": "慢享 · 耐心 +25%，每单 -2",
	"day_fuel": "强火 · 加工 +25%，晨间费用 $10",
	"day_purchase": "采购 · 设备价格 -3，每单 -1",
	"day_premium": "精品 · 每单 +5，耐心 -15秒",
	"day_clean": "保洁 · 全天无污渍，晨间费用 $8"
}


static func daily_fee(key: String) -> int:
	return int({"day_fuel": 10, "day_clean": 8}.get(key, 0))


static func daily_payout(s: Dictionary) -> int:
	return int({"day_rush": 3, "day_comfort": -2, "day_purchase": -1, "day_premium": 5}.get(s.get("daily", ""), 0))


static func account(s: Dictionary) -> void:
	# Called after closing or losing. An identical reliable result or a
	# repeated summary cannot count one day twice.
	if s.get("accounted_day", 0) >= s.day:
		return
	s.total_income = s.get("total_income", 0) + s.income
	s.total_cost = s.get("total_cost", 0) + s.cost
	s.total_tips = s.get("total_tips", 0) + s.tips
	s.accounted_day = s.day


static func run_name(s: Dictionary) -> String:
	match s.get("variant", "standard"):
		"timed": return ("%d日限时" % s.limit)
		"endless": return "长期经营"
		"seeded": return "种子挑战"
		_: return "十二日经营"


static func start(s, mode, family, layout, theme, seed_value, variant := "standard", days := 12, chapter := 1):
	if mode != "career" or variant not in ["standard", "timed", "endless", "seeded"]:
		variant = "standard"
	chapter = clampi(chapter,1,Tutorial.NAMES.size())
	var limit := 12
	if mode == "quick":
		limit = Tutorial.CUSTOMERS[chapter-1].size()
	elif variant == "timed":
		limit = 20 if days == 20 else 10
	s.merge(
		{
			"mode": mode,
			"family": Tutorial.FAMILY[chapter-1] if mode == "quick" else clampi(family,0,Menu.Book.FAMILIES.size()-1),
			"chapter": chapter if mode == "quick" else 0,
			"layout": layout,
			"theme": theme,
			"seed": Seed.normalize(seed_value),
			"events": [],
			"pending": [],
			"offers": QUICK.duplicate(),
			"hold": "",
			"roll": 0,
			"elapsed": 0.0,
			"endless": variant == "endless",
			"variant": variant,
			"daily": "",
			"total_income": 0,
			"total_cost": 0,
			"total_tips": 0,
			"accounted_day": 0,
			"accounting_start_day": 1,
			"tips": 0,
			"spills": [],
			"bin": 0,
			"discount": 0,
			"offline": [],
			"cost": 0,
			"limit": limit,
			"clock": 0.0,
			"special": false,
			"reserved_table": -1
		}
	)
	if mode == "quick" and chapter > 1:
		s.layout = chapter-1
		s.theme = (chapter-1) % Layout.THEMES.size()
		s.stations = Layout.make(s.layout,s.family,chapter*101,Tutorial.DISHES[chapter-1])
		if chapter == 6:
			s.rep = 4
			s.plates = 6
			refresh(s)
	elif mode != "quick":
		s.stations = Layout.make(layout, family, s.seed)
		s.money = 80 if mode == "career" else 1000
		s.plates = 6
		s.rep = 5
		refresh(s)


static func sample(s, keys, count, salt):
	var rng := Seed.stream(s.seed,Seed.DOMAIN_DAY,s.day,salt)
	var remaining = keys.duplicate()
	remaining.sort()
	var out = []
	while out.size() < count and remaining:
		out.append(remaining.pop_at(rng.randi_range(0, remaining.size() - 1)))
	return out


static func finale(s: Dictionary) -> bool:
	return s.mode == "quick" and s.get("chapter",0) == 6


static func refresh(s):
	if s.mode == "quick":
		if finale(s):
			s.offers = ["counter","decor","plates"] + (["table"] if s.day >= 2 else []) + (["washer"] if s.day >= 3 else [])
		return
	if s.mode == "practice":
		s.offers = Menu.SHOP.keys()
		return
	s.offers = ["counter", "plates", "belt", "grab", "research"]
	if s.hold != "" and not s.offers.has(s.hold):
		s.offers.append(s.hold)
	var pool = Menu.SHOP.keys()
	for id in s.offers:
		pool.erase(id)
	s.offers.append_array(sample(s, pool, 6, s.roll))


static func finish(s):
	if s.mode == "practice":
		return
	if s.events.has("clean"):
		s.cost += mini(s.money, 5)
		s.money = maxi(s.money - 5, 0)
	account(s)
	s.phase = "won" if s.day >= s.limit and not s.endless else "summary"
	if s.mode == "career" and s.phase == "summary" and s.get("variant", "standard") == "timed":
		s.pending = sample(s, DAILY.keys(), 3, 149)
		# Every offer set has at least one policy a cash-poor restaurant
		# can choose; the fee is charged to tomorrow's operating account.
		if s.pending.all(func(key): return daily_fee(key) > s.money):
			s.pending[-1] = "day_purchase"
	elif s.mode == "career" and s.day % 3 == 0 and s.phase == "summary":
		var pool = EVENTS.keys()
		for id in s.events:
			pool.erase(id)
		if pool.size() < 3:
			pool.append_array(["grant", "spares", "stars"])
		s.pending = sample(s, pool, 3, 99)


static func menu(s) -> Array:
	return Tutorial.menu(s.chapter) if s.mode == "quick" else Menu.family(s.family)


static func arrival_menu(s) -> Array:
	var full := menu(s)
	return full.slice(0,int(Tutorial.daily_value(s.chapter,s.day,"menu",full.size()))) if s.mode == "quick" else full


static func count(s):
	if s.mode == "quick":
		return Tutorial.CUSTOMERS[s.chapter-1][s.day-1]
	return mini(32, 3 + s.day + (s.players - 1) * 2 + int(s.events.has("rush")) * 2 + int(s.get("daily", "") == "day_rush") * 2)


static func interval(s):
	if s.mode == "quick":
		var shared:float=Tutorial.daily_value(s.chapter,s.day,"interval",Tutorial.INTERVAL[s.chapter-1])
		return Tutorial.daily_value(s.chapter,s.day,"solo_interval",shared) if s.players==1 else shared
	var fraction = float(s.spawned) / s.total
	var peak = (fraction > .2 and fraction < .42) or (fraction > .64 and fraction < .86)
	return maxf(10, 28.0 - s.day * .75 - (s.players - 1) * 2) * (0.68 if peak else 1.0) * (.85 if s.get("daily", "") == "day_rush" else 1.0)


# Mode-local admission pacing. The authored menu, guest budget, patience
# and economics stay intact. The interval is a stagger between guests,
# not a reason to leave an otherwise healthy restaurant empty.
static func service_target(s, capacity: int) -> int:
	if s.mode == "quick" and s.chapter == 1 and s.day == 1:
		return 1
	return mini(maxi(1,capacity),2 if s.players == 1 else 3)


static func arrival_gap(s, size: int) -> float:
	if s.mode == "practice" or (s.mode == "quick" and s.chapter == 1 and s.day == 1):
		return interval(s)*size
	# Keep a genuine entrance stagger. Advanced single-chef recipes still
	# need lead time, but do not wait the entire original service interval.
	var ratio:=0.48 if s.players==1 else 0.58
	return maxf(9.0,interval(s)*ratio)*size


# Before the order is accepted, let a busy chef greet the next guest.
# Actual cooking/serving deadlines still use patience(s), unchanged.
static func order_patience(s) -> float:
	if finale(s):
		return 105.0-4.0*s.day
	if s.mode == "quick":
		if s.players == 1:
			return maxf(65.0,interval(s)*1.35)
		if s.chapter > 1:
			return 90.0
	return 65.0


static func patience(s):
	if s.mode == "quick":
		var base:float = Tutorial.daily_value(s.chapter,s.day,"patience",Tutorial.PATIENCE[s.chapter-1])
		# Only the final lesson includes the optional shop/patience upgrade.
		if finale(s):
			var extra := clampi(s.stations.filter(func(m):return m.kind == "decor").size()-1,0,2)
			base += extra*5.0
		return base
	var base = maxf(65, 112 - s.day * 2) - 10 * int(s.events.has("tips"))
	for m in s.stations:
		if m.kind == "decor":
			base += 5
	var policy: String = s.get("daily", "")
	base -= int({"day_rush": 10, "day_premium": 15}.get(policy, 0))
	return base * (1.25 if s.events.has("calm") or policy == "day_comfort" else 1.0) + [0, 5, 10, 4, 0, 0, 6, 12, 0, 0][s.theme]


# The new day restores the full clean-plate stock and the original
# appliances (pots, pans, mixing bowls, pizza trays). Cold storage may keep
# loose ingredients, but cannot create a second copy of a restored vessel.
# Use canonical item classes, not the restaurant's list of sellable dishes.
static func keeps_overnight(item: String) -> bool:
	var id := Menu.item_id(item)
	var state = Menu.State
	var food = state.FoodRules
	if id == state.Item.EMPTY or id == state.Item.DIRTY_PLATES or id in state.PLATE_MASK:
		return false
	if id in state.POTS or id in state.SKILLETS or id in state.BURNT or id == state.Item.BURNT_TRAY:
		return false
	if food.bowl(id) or food.on_tray(id):
		return false
	# Cooked pizza and batter outcomes still represent food on their
	# original tray/bowl, although the output ID differs from the input.
	var original = state.COOKED.find_key(id)
	if original != null and (food.on_tray(original) or food.bowl(original)):
		return false
	return true


static func next_day(s,kitchen):
	s.day += 1
	s.phase = "prep"
	kitchen.reset_inventory(s)
	s.guests.clear()
	s.reserved_table = -1
	for m in s.stations:
		if m.kind != "cold" or not keeps_overnight(m.item):
			m.item = preload("res://modes/restaurant/rules/cooking.gd").initial_item(m.kind)
		m.units = 0
		m.time = 0.0
		m.guest = -1
		m.erase("fire")
		m.erase("cooldown")
	s.spills.clear()
	s.bin = 0
	s.roll = 0
	s.income = 0
	s.tips = 0
	s.cost = daily_fee(s.get("daily", ""))
	s.money -= s.cost
	s.spawned = 0
	s.elapsed = 0.0
	s.clock = 0.0
	s.next = 0.0
	s.round += 1
	refresh(s)
