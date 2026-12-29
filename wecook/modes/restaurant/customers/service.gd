extends RefCounted
const Day = preload("res://modes/restaurant/rules/day.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")
const TYPES = ["散客", "急客", "常客", "美食家", "外带", "预约", "家庭"]
const QUEUE_PATIENCE := 100.0
const GROUP_RESERVE_AFTER := 20.0
const BOOKING_LEAD := 12.0
var seats = {}
var groups = []
var routes = {}
var pickup_station := -1
var pickup_path: Array = []


func prepare(s):
	seats = Layout.seats(s.stations)
	groups = Layout.clusters(s.stations, seats)
	routes = Map.routes(s.stations)
	pickup_station = -1
	pickup_path.clear()
	for i in s.stations.size():
		var m: Dictionary = s.stations[i]
		if m.kind != "pass" or not m.get("pickup", false):
			continue
		var path := Map.pickup_route(routes, m)
		if not path.is_empty():
			pickup_station = i
			pickup_path = path
			break
	s.reserved_table = -1


func _party_size(s) -> int:
	var capacity = 1
	for group in groups:
		capacity = maxi(capacity, group.size())
	var size = 1
	var career = s.mode != "quick"
	if career and s.day >= 2:
		size = mini(
			mini(s.total - s.spawned, capacity), 1 + (s.day + s.spawned + s.seed) % mini(s.day, 4)
		)
	return size


func _party_type(s, size: int) -> String:
	var career: bool = s.mode != "quick"
	var type: String = "家庭" if size > 1 else (TYPES[(s.day + s.spawned) % 6] if career else "散客")
	# A legacy/full floor plan without a pickup counter has no takeout route.
	return "散客" if type == "外带" and pickup_station < 0 else type


func _station(g: Dictionary) -> int:
	return int(g.get("pickup", -1)) if int(g.get("pickup", -1)) >= 0 else int(g.table)


func _route(g: Dictionary) -> Array:
	return pickup_path if int(g.get("pickup", -1)) >= 0 else Map.path(routes, seats[g.table])


func _available(s, index: int) -> bool:
	return index >= 0 and index < s.stations.size() and s.stations[index].guest < 0 and s.stations[index].item == ""


# Keep one real table free for an incoming booking for at most twelve
# seconds. Do not take the cluster already owed to an older waiting group.
func _reserve_booking(s) -> void:
	if s.spawned >= s.total or s.next > BOOKING_LEAD or _party_type(s, _party_size(s)) != "预约":
		s.reserved_table = -1
		return
	if _available(s, s.get("reserved_table", -1)):
		return
	s.reserved_table = -1
	var protected_group := -1
	for i in s.guests.size():
		var waiting: Dictionary = s.guests[i]
		if i == waiting.first and waiting.state == "queue":
			var candidate := reserve_group(s, waiting)
			if candidate >= 0:
				protected_group = candidate
				break
	var best_capacity := 5
	for i in groups.size():
		if i == protected_group:
			continue
		var group: Array = groups[i]
		if group.size() >= best_capacity:
			continue
		var free := _free_tables(s, group)
		if free.is_empty():
			continue
		s.reserved_table = free[0]
		best_capacity = group.size()

# The front plinth is occupied by static terrace props at z=6.6m.
# Wait in the central entrance for two people, then along the open sidewalk
# beyond the veranda. Nine unique positions per row, no duplicate x=0.
static func queue_slot(index: int) -> Vector2:
	if index < 2:
		return Vector2(0,5.0+index*.9)
	var slot := (index-2)%9
	var x := ceilf(slot/2.0) * .9 * (-1.0 if slot%2 == 1 else 1.0)
	return Vector2(x,6.9+floorf((index-2)/9.0)*.9)


static func _queue_goal(pos: Vector2, target: Vector2) -> Vector2:
	# Turning onto the center lane before coming closer to the entrance
	# prevents a diagonal path across a bench, crate or flower bed.
	if target.y < 6.5 and absf(pos.x) > .01:
		return Vector2(0,pos.y)
	return target


static func _enter(g: Dictionary) -> void:
	g.state = "enter"
	# Negative steps belong to the exterior approach, not the interior path.
	# No teleport: first walk to the entrance lane, then the door route.
	g.step = -2


func arrive(s):
	var size := _party_size(s)
	var career: bool = s.mode != "quick"
	var first = s.guests.size()
	var family = Day.menu(s)
	var type := _party_type(s, size)
	var queued: int = s.guests.filter(func(g):return g.state=="queue").size()
	for i in size:
		var dish = family[(s.spawned + s.day - 1) % family.size()] if not career else family[(s.spawned + s.day - 1) % mini(family.size(), s.day if s.mode == "career" else family.size())]
		var courses = [dish]
		s.guests.append(
			{
				"state": "queue",
				"main": dish,
				"dish": courses.pop_front(),
				"courses": courses,
				"extras": 0,
				"table": -1,
				"pickup": pickup_station if type == "外带" else -1,
				"left": QUEUE_PATIENCE,
				"pos": queue_slot(queued+i),
				"step": 0,
				"first": first,
				"size": size,
				"type": type,
				"limit": Day.patience(s)
			}
		)
		s.spawned += 1
	var reserved: int = s.get("reserved_table", -1)
	if type == "预约" and _available(s, reserved):
		var g: Dictionary = s.guests[first]
		g.table = reserved
		_enter(g)
		s.stations[reserved].guest = first
	s.reserved_table = -1
	s.next = Day.interval(s) * size


func party(s, g):
	return s.guests.slice(g.first, g.first + g.size)


func _free_tables(s, group: Array) -> Array:
	return group.filter(func(idx): return idx != s.get("reserved_table", -1) and _available(s, idx))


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
	var pickup: int = g.get("pickup", -1)
	if pickup >= 0:
		if _available(s, pickup):
			s.stations[pickup].guest = g.first
			_enter(g)
		return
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
			_enter(member)
		return


func order(s, m, p):
	if m.item == "dirty" and s.hands[p] == "":
		s.hands[p] = "dirty"
		s.hand_units[p] = maxi(1,m.units)
		s.hand_heat[p] = 0.0
		m.item = ""
		m.units = 0
		return "收盘"
	if m.guest < 0:
		return "等待外带顾客" if m.get("pickup", false) else "等待顾客入座"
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
	s.hand_units[p] = 0
	s.hand_heat[p] = 0.0
	g.fast = g.left > g.limit * .65
	if g.dish == g.main:
		if g.get("pickup", -1) >= 0:
			# Transfer food to the takeaway handoff and return its clean
			# serving plate. It never occupies a dining table or creates dirty dishes.
			s.stock += 1
		else:
			m.item = g.dish
	if g.courses:
		g.dish = g.courses.pop_front()
		g.left = g.limit if g.dish == g.main else 50.0
		return "下一道 · " + Menu.ITEMS[g.dish][0]
	if g.get("pickup", -1) >= 0:
		pay(s, m, g)
		return "外带已交付"
	g.state = "ready"
	if party(s, g).all(func(x): return x.state == "ready"):
		for member in party(s, g):
			member.state = "eat"
			member.left = 5.0
	return "上菜"


func miss(s, g):
	s.rep -= 1
	s.missed += g.size
	for i in g.size:
		var member: Dictionary = s.guests[g.first + i]
		var station := _station(member)
		if station < 0 or s.stations[station].guest != g.first + i:
			member.state = "done"
		elif member.state == "enter" and member.step < 0:
			# A party can time out while another member is still outside.
			# Release that reserved seat without indexing the interior path.
			s.stations[station].guest = -1
			member.state = "done"
		else:
			var table = s.stations[station]
			if member.get("pickup", -1) < 0 and table.item != "":
				table.item = "dirty"
				table.units = 1
			member.state = "leave"
			member.step = mini(member.step, _route(member).size() - 1)
	if s.rep <= 0:
		s.phase = "lost"
		Day.account(s)


func pay(s, m, g):
	var pickup: bool = g.get("pickup", -1) >= 0
	var tip = 0
	if s.mode != "quick":
		tip = {"美食家": 4, "常客": 2, "预约": 3}.get(g.type, 1) + int(g.get("fast", false)) * 2
		tip += int("tips" in s.events) * 4 + int("rush" in s.events) * 3
		if "regular" in s.events and s.income == 0:
			tip += 18
		if not pickup and not "clean" in s.events and s.get("daily", "") != "day_clean" and s.served % 2 == 0:
			var tile = Map.path(routes, seats[g.table])
			if tile.size() >= 2 and not s.spills.has(tile[-2]):
				s.spills.append(tile[-2])
	var payment = Menu.PRICES[g.main if pickup else m.item] + tip + g.extras + Day.daily_payout(s)
	s.tips += tip
	s.income += payment
	s.money += payment
	s.served += 1
	m.item = "" if pickup else "dirty"
	m.units = 0 if pickup else 1
	g.state = "leave"


func tick(s, dt):
	s.elapsed += dt
	s.next -= dt
	_reserve_booking(s)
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
			if i == g.first:
				seat(s, g, protected_group)
				if g.state == "queue" and protected_group < 0:
					# Later parties may still use every other cluster. Only one
					# older blocked group gets priority, without a persistent lock.
					protected_group = reserve_group(s, g)
			if g.state == "queue":
				g.pos = g.pos.move_toward(_queue_goal(g.pos,queue_slot(queue)),dt*2.6)
				queue += 1
				g.left -= dt
				if g.left <= 0 and s.mode != "practice":
					miss(s, g)
				continue
		var m = s.stations[_station(g)]
		if g.state in ["enter", "leave"]:
			var path: Array = _route(g)
			# Members walking to the same party avoid merging into one model,
			# including while approaching from the sidewalk.
			if g.state == "enter" and i > g.first:
				var previous: Dictionary = s.guests[i-1]
				if previous.state == "enter" and g.pos.distance_to(previous.pos)<.65:
					continue
			if g.step < 0:
				if g.state == "enter":
					# Walk the central approach from the queue, avoiding terrace furniture.
					var exterior_goal := Vector2(0,g.pos.y) if g.step == -2 else Vector2(0,5)
					g.pos = g.pos.move_toward(exterior_goal,dt*2.6)
					if g.pos == exterior_goal: g.step += 1
				else:
					# Exit on the right-hand side of the entrance, not through the line.
					var exit_goal := Vector2(.62,5.9)
					g.pos = g.pos.move_toward(exit_goal,dt*2.6)
					if g.pos == exit_goal:
						g.state = "done"
						m.guest = -1
				continue
			var goal = Vector2(path[g.step])
			g.pos = g.pos.move_toward(goal, dt * 2.6)
			if g.pos == goal:
				g.step += 1 if g.state == "enter" else -1
				if g.step >= path.size():
					g.step = path.size() - 1
					g.state = "order"
					g.left = 65.0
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
