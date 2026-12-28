extends RefCounted
const Day = preload("res://modes/restaurant/rules/day.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")
const TYPES = ["散客", "急客", "常客", "美食家", "外带", "预约", "家庭"]
const QUEUE_PATIENCE := 100.0
const GROUP_RESERVE_AFTER := 20.0
var seats = {}
var groups = []
var routes = {}


func prepare(s):
	seats = Layout.seats(s.stations)
	groups = Layout.clusters(s.stations, seats)
	routes = Map.routes(s.stations)


func arrive(s):
	var capacity = 1
	for group in groups:
		capacity = maxi(capacity, group.size())
	var size = 1
	var career = s.mode != "quick"
	if career and s.day >= 2:
		size = mini(
			mini(s.total - s.spawned, capacity), 1 + (s.day + s.spawned + s.seed) % mini(s.day, 4)
		)
	var first = s.guests.size()
	var family = Menu.family(s.family)
	var type = "家庭" if size > 1 else TYPES[(s.day + s.spawned) % 6] if career else "散客"
	for i in size:
		var dish = "deluxe" if s.day > 1 and s.spawned % 2 == 1 else "burger"
		if career:
			dish = family[(s.spawned + s.day - 1) % mini(5, s.day if s.mode == "career" else 5)]
		var courses = []
		if s.events.has("starter") and s.spawned % 3 == 0:
			courses.append("starter")
		courses.append(dish)
		if s.events.has("extra") and s.spawned % 2 == 0:
			courses.append("juice")
		if s.events.has("sweet") and s.spawned % 3 == 1:
			courses.append("sweet")
		s.guests.append(
			{
				"state": "queue",
				"main": dish,
				"dish": courses.pop_front(),
				"courses": courses,
				"extras": 0,
				"table": -1,
				"left": QUEUE_PATIENCE,
				"pos": Vector2(0, 5),
				"step": 0,
				"first": first,
				"size": size,
				"type": type,
				"limit": Day.patience(s)
			}
		)
		s.spawned += 1
	s.next = Day.interval(s) * size


func party(s, g):
	return s.guests.slice(g.first, g.first + g.size)


func _free_tables(s, group: Array) -> Array:
	return group.filter(func(idx): return s.stations[idx].guest < 0 and s.stations[idx].item == "")


# Prefer the cluster nearest to freeing enough tables, then minimise excess
# capacity. Exact ties retain the authored station order. This reservation
# is transient, derived from the host's existing queue state every tick.
func reserve_group(s, g) -> int:
	if g.size <= 1 or g.left > QUEUE_PATIENCE - GROUP_RESERVE_AFTER:
		return -1
	var best := -1
	var most_free := -1
	var capacity := 5
	for i in groups.size():
		var group: Array = groups[i]
		if group.size() < g.size:
			continue
		var free := _free_tables(s, group).size()
		if free > most_free or (free == most_free and group.size() < capacity):
			best = i
			most_free = free
			capacity = group.size()
	return best


# Counts are display-only and work identically on host and snapshot replicas.
static func queue_summary(s: Dictionary) -> Vector4i:
	var counts := Vector4i.ZERO
	for i in s.guests.size():
		var g: Dictionary = s.guests[i]
		match g.state:
			"queue":
				counts.x += int(i == g.first)
				counts.y += 1
			"order": counts.z += 1
			"wait": counts.w += 1
	return counts


func seat(s, g, blocked_group := -1):
	for group_id in groups.size():
		if group_id == blocked_group:
			continue
		var free := _free_tables(s, groups[group_id])
		if free.size() < g.size:
			continue
		for k in g.size:
			var idx = g.first + k
			var member = s.guests[idx]
			member.table = free[k]
			s.stations[free[k]].guest = idx
			member.state = "enter"
			member.pos = Vector2(0, 5)
		return


func order(s, m, p):
	if m.item == "dirty" and s.hands[p] == "":
		s.hands[p] = "dirty"
		m.item = ""
		return "收盘"
	if m.guest < 0:
		return "等待顾客入座"
	var g = s.guests[m.guest]
	if g.state == "order":
		if party(s, g).any(func(x): return x.state == "enter"):
			return "等待同桌入座"
		for member in party(s, g):
			member.state = "wait"
			member.left = member.limit * (.8 if member.type == "急客" else 1.0)
		return "已点餐"
	if g.state != "wait" or g.dish != s.hands[p]:
		return "请核对订单"
	s.hands[p] = ""
	g.fast = g.left > g.limit * .65
	if g.dish == g.main:
		m.item = g.dish
	else:
		g.extras += {"juice": 8, "starter": 6, "sweet": 9}[g.dish]
	if g.courses:
		g.dish = g.courses.pop_front()
		g.left = g.limit if g.dish == g.main else 50.0
		return "下一道 · " + Menu.ITEMS[g.dish][0]
	g.state = "ready"
	if party(s, g).all(func(x): return x.state == "ready"):
		for member in party(s, g):
			member.state = "eat"
			member.left = 1.0 if member.type == "外带" else 5.0
	return "上菜"


func miss(s, g):
	s.rep -= 1
	s.missed += g.size
	for member in party(s, g):
		if member.table < 0:
			member.state = "done"
		else:
			var table = s.stations[member.table]
			if table.item != "":
				table.item = "dirty"
			member.state = "leave"
			member.step = mini(member.step, Map.path(routes, seats[member.table]).size() - 1)
	if s.rep <= 0:
		s.phase = "lost"


func pay(s, m, g):
	var tip = 0
	if s.mode != "quick":
		tip = {"美食家": 4, "常客": 2, "预约": 3}.get(g.type, 1) + int(g.get("fast", false)) * 2
		tip += int("tips" in s.events) * 4 + int("rush" in s.events) * 3
		if "regular" in s.events and s.income == 0:
			tip += 18
		if not "clean" in s.events and s.served % 2 == 0:
			var tile = Map.path(routes, seats[g.table])
			if tile.size() >= 2 and not s.spills.has(tile[-2]):
				s.spills.append(tile[-2])
	var payment = Menu.PRICES[m.item] + tip + g.extras
	s.tips += tip
	s.income += payment
	s.money += payment
	s.served += 1
	m.item = "dirty"
	g.state = "leave"


func tick(s, dt):
	s.elapsed += dt
	s.next -= dt
	if s.spawned < s.total and s.next <= 0:
		arrive(s)
	var done = 0
	var queue = 0
	var protected_group := -1
	for i in s.guests.size():
		var g = s.guests[i]
		if s.rep <= 0:
			break
		if g.state == "done":
			done += 1
			continue
		if g.state == "queue":
			g.pos = Vector2(queue % 9 - 4 if queue else 0, 5 + floori(queue / 9.0))
			if i == g.first:
				seat(s, g, protected_group)
				if g.state == "queue" and protected_group < 0:
					# Later parties may still use every other cluster. Only one
					# older blocked group gets priority, without a persistent lock.
					protected_group = reserve_group(s, g)
			if g.state == "queue":
				queue += 1
				g.left -= dt
				if g.left <= 0 and s.mode != "practice":
					miss(s, g)
				continue
		var m = s.stations[g.table]
		if g.state in ["enter", "leave"]:
			var path = Map.path(routes, seats[g.table])
			var goal = Vector2(path[g.step])
			g.pos = g.pos.move_toward(goal, dt * 2.6)
			if g.pos == goal:
				g.step += 1 if g.state == "enter" else -1
				if g.step >= path.size():
					g.step = path.size() - 1
					g.state = "order"
					g.left = 65.0
				elif g.step < 0:
					g.state = "done"
					m.guest = -1
			continue
		if g.state == "ready" or (s.mode == "practice" and g.state != "eat"):
			continue
		g.left -= dt
		if g.left <= 0:
			if g.state == "eat":
				pay(s, m, g)
			else:
				miss(s, g)
	if done == s.total:
		if s.mode == "practice":
			s.spawned = 0
			s.guests.clear()
			s.next = 0
		else:
			Day.finish(s)
