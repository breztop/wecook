extends Resource
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")
const REPEAT = {"grant": "社区补贴 · 领取 50 金币", "spares": "餐具赞助 · 获赠两只净盘", "stars": "口碑回暖 · 增加 1 点信誉"}
const EVENTS = {
	"rush": "午市加席 · 每天多接待两人，单价 +3",
	"oven": "火力提升 · 加工速度 +25%",
	"calm": "舒心服务 · 等餐耐心 +25%",
	"tips": "美食专栏 · 每单 +4，耐心 -10 秒",
	"regular": "熟客卡 · 每天第一单额外 +18",
	"clean": "保洁合同 · 无污渍，每天收取 5 金币",
	"starter": "迎宾沙拉 · 加送前菜台，部分订单加收 $6",
	"sweet": "饭后甜点 · 加送甜品台，部分订单加收 $9",
	"extra": "果汁加点 · 加送饮料机，饮品每杯 +8",
	"credit": "开店补助 · 立即获得 65 金币"
}
const QUICK = ["counter", "grill", "plates", "washer"]


static func start(s, mode, family, layout, theme, seed_value):
	s.merge(
		{
			"mode": mode,
			"family": family,
			"layout": layout,
			"theme": theme,
			"seed": seed_value,
			"events": [],
			"pending": [],
			"offers": QUICK.duplicate(),
			"hold": "",
			"roll": 0,
			"elapsed": 0.0,
			"endless": false,
			"tips": 0,
			"spills": [],
			"bin": 0,
			"discount": 0,
			"offline": [],
			"cost": 0,
			"limit": 3 if mode == "quick" else 12,
			"clock": 0.0,
			"special": false,
			"reserved_table": -1
		}
	)
	if mode != "quick":
		s.stations = Layout.make(layout, family, seed_value)
		s.money = 80 if mode == "career" else 1000
		s.stock = 6
		s.plates = 6
		s.rep = 5
		refresh(s)


static func sample(s, keys, count, salt):
	var rng = RandomNumberGenerator.new()
	rng.seed = s.seed + s.day * 1033 + salt * 37
	var remaining = keys.duplicate()
	var out = []
	while out.size() < count and remaining:
		out.append(remaining.pop_at(rng.randi_range(0, remaining.size() - 1)))
	return out


static func refresh(s):
	if s.mode == "quick":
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
	s.phase = "won" if s.day == s.limit and not s.endless else "summary"
	if s.mode == "career" and s.day % 3 == 0 and s.phase == "summary":
		var pool = EVENTS.keys()
		for id in s.events:
			pool.erase(id)
		if pool.size() < 3:
			pool.append_array(["grant", "spares", "stars"])
		s.pending = sample(s, pool, 3, 99)


static func count(s):
	if s.mode == "quick":
		return (
			Menu.COUNTS[s.players - 1][s.day - 1]
			if s.players <= 2
			else [6, 9, 12][s.day - 1] + (s.players - 2) * 2
		)
	return mini(32, 3 + s.day + (s.players - 1) * 2 + int(s.events.has("rush")) * 2)


static func interval(s):
	if s.mode == "quick":
		return float(Menu.INTERVAL[s.day - 1])
	var fraction = float(s.spawned) / s.total
	var peak = (fraction > .2 and fraction < .42) or (fraction > .64 and fraction < .86)
	return maxf(10, 28.0 - s.day * .75 - (s.players - 1) * 2) * (0.68 if peak else 1.0)


static func patience(s):
	if s.mode == "quick":
		return float(Menu.PATIENCE[s.day - 1])
	var base = maxf(65, 112 - s.day * 2) - 10 * int(s.events.has("tips"))
	for m in s.stations:
		if m.kind == "decor":
			base += 5
	return base * (1.25 if s.events.has("calm") else 1.0) + [0, 5, 10, 4, 0, 0, 6, 12][s.theme]


static func next_day(s):
	s.day += 1
	s.phase = "prep"
	s.stock = s.plates
	s.hands.fill("")
	s.guests.clear()
	s.reserved_table = -1
	for m in s.stations:
		if m.kind != "cold" or m.item in Menu.PRICES or m.item in ["dirty", "plate"]:
			m.item = ""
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
	s.cost = 0
	s.spawned = 0
	s.elapsed = 0.0
	s.clock = 0.0
	s.next = 0.0
	s.round += 1
	refresh(s)
