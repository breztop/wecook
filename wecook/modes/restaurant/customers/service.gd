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
var seat_paths := {}
var queue_targets := {}
const ENTRY_SPACING := .65
const ENTRY_SPACING_SQ := ENTRY_SPACING * ENTRY_SPACING


func prepare(s):
	seats = Layout.seats(s.stations)
	groups = Layout.clusters(s.stations, seats)
	routes = Map.routes(s.stations)
	seat_paths.clear()
	queue_targets.clear()
	for table in seats:
		seat_paths[table] = Map.path(routes, seats[table])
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
	if Day.finale(s) and s.day >= 4:
		# Small parties arrive alongside individual orders; keep an explicit
		# 2-seat maximum to avoid an artificial four-seat deadlock in the lesson.
		size=mini(mini(s.total-s.spawned,capacity),2 if (s.spawned+s.day)%3==0 else 1)
	elif career and s.day >= 2:
		size = mini(
			mini(s.total - s.spawned, capacity), 1 + (s.day + s.spawned + s.seed) % mini(s.day, 4)
		)
	return size


func _party_type(s, size: int) -> String:
	var career: bool = s.mode != "quick"
	var type: String = "家庭" if size > 1 else (TYPES[(s.day + s.spawned) % 6] if career else "散客")
	if Day.finale(s) and size==1 and s.day>=3:
		var kinds := ["散客","外带","常客","美食家"] if s.day==3 else ["外带","常客","急客","美食家","预约","散客"]
		type=kinds[(s.day+s.spawned)%kinds.size()]
	# A legacy/full floor plan without a pickup counter has no takeout route.
	return "散客" if type == "外带" and pickup_station < 0 else type


func _station(g: Dictionary) -> int:
	return int(g.get("pickup", -1)) if int(g.get("pickup", -1)) >= 0 else int(g.table)


func _route(g: Dictionary) -> Array:
	return pickup_path if int(g.get("pickup", -1)) >= 0 else seat_paths[g.table]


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


static func _enter(g: Dictionary) -> void:
	g.state = "enter"
	# Negative steps belong to the exterior approach, not the interior path.
	# No teleport: first walk to the entrance lane, then the door route.
	g.step = -2


func arrive(s):
	var size := _party_size(s)
	var career: bool = s.mode != "quick"
	var first = s.guests.size()
	var family = Day.arrival_menu(s)
	var type := _party_type(s, size)
	# A reserved guest may still occupy an exterior queue slot until its
	# turn through the entrance. Do not spawn a new guest on that model.
	var outside: Array = []
	for guest in s.guests:
		if guest.state == "queue" or (guest.state == "enter" and guest.step < 0):
			outside.append(guest.pos)
	# Append behind existing guests, then choose an unoccupied spot. A new
	# arrival must not jump into a front slot while the queue is compressing.
	var slot := outside.size()
	for index in queue_targets:
		if index<s.guests.size() and s.guests[index].state=="queue":
			outside.append(queue_slot(queue_targets[index]))
	for i in size:
		while outside.any(func(pos):return Vector2(pos).distance_to(queue_slot(slot))<.8):
			slot += 1
		var spawn_pos := queue_slot(slot)
		queue_targets[s.guests.size()]=slot
		outside.append(spawn_pos)
		slot += 1
		var dish = family[(s.spawned + s.day - 1) % family.size()] if not career else family[(s.spawned + s.day - 1) % mini(family.size(), s.day if s.mode == "career" else family.size())]
		s.guests.append(
			{
				"state": "queue",
				"dish": dish,
				"table": -1,
				"pickup": pickup_station if type == "外带" else -1,
				"left": QUEUE_PATIENCE,
				"pos": spawn_pos,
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
	s.next = Day.arrival_gap(s, size)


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


func order(s, m, p,kitchen):
	if m.item == "dirty" and kitchen.held(p) == Menu.I.EMPTY:
		kitchen.set_hand(s,p,Menu.I.DIRTY_PLATES,0.0,maxi(1,m.units))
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
	if g.state != "wait" or g.dish != Menu.key(kitchen.held(p)):
		return "请核对订单"
	kitchen.set_hand(s,p,Menu.I.EMPTY)
	g.fast = g.left > g.limit * .65
	if g.get("pickup", -1) >= 0:
		# A takeaway returns its plate without occupying a dining table.
		kitchen.add_stock(s,1)
		pay(s, m, g)
		return "外带已交付"
	m.item = g.dish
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
	if s.mode != "quick" or Day.finale(s):
		tip = {"美食家": 4, "常客": 2, "预约": 3}.get(g.type, 1) + int(g.get("fast", false)) * 2
		tip += int("tips" in s.events) * 4 + int("rush" in s.events) * 3
		if "regular" in s.events and s.income == 0:
			tip += 18
		if (not Day.finale(s) or s.day>=4) and not pickup and not "clean" in s.events and s.get("daily", "") != "day_clean" and s.served % 2 == 0:
			var tile: Array = seat_paths[g.table]
			if tile.size() >= 2 and not s.spills.has(tile[-2]):
				s.spills.append(tile[-2])
	var payment = Menu.PRICES[g.dish] + tip + Day.daily_payout(s)
	s.tips += tip
	s.income += payment
	s.money += payment
	s.served += 1
	m.item = "" if pickup else "dirty"
	m.units = 0 if pickup else 1
	g.state = "leave"


# Each sidewalk row has a single lateral merge into the central lane.
# Guests already on the lane follow one another at a safe distance, so
# independent parties can enter in a pipeline instead of merging models.
# No new snapshot field: priority is derived from existing step and pos.
static func entrance_merges(guests: Array) -> Dictionary:
	var rows := {}
	for i in guests.size():
		var g: Dictionary = guests[i]
		if g.state != "enter" or g.step != -2: continue
		var row := roundi(g.pos.y*100)
		if not rows.has(row) or absf(g.pos.x)<absf(guests[rows[row]].pos.x):
			rows[row]=i
	return rows


static func entrance_move(guests: Array, index: int, goal: Vector2, dt: float) -> Vector2:
	var g: Dictionary = guests[index]
	var pos: Vector2 = g.pos
	var next := pos.move_toward(goal,dt*2.6)
	if next==pos:return pos
	for j in guests.size():
		if j==index:continue
		var other: Dictionary=guests[j]
		if other.state!="enter":continue
		var their_pos:Vector2=other.pos
		# A guest must not move closer than the visual body spacing. Guests
		# moving away or already on diverging branches never block each other.
		var separation:=next.distance_squared_to(their_pos)
		if separation<ENTRY_SPACING_SQ and separation<pos.distance_squared_to(their_pos):
			# Only the designated row merge yields to side guests. A person
			# in the centre lane cannot be blocked by someone behind them.
			if g.step==-1 and their_pos.y>pos.y:continue
			return pos
	return next


# Compress empty queue spots only when the proposed motion cannot crowd
# another waiting model. Seating never depends on this cosmetic distance.
static func queue_move(guests: Array, index: int, goal: Vector2, dt: float) -> Vector2:
	var pos: Vector2 = guests[index].pos
	var next := pos.move_toward(goal,dt*2.6)
	if next==pos:return pos # Stationary line has no pairwise work.
	for j in guests.size():
		if j==index or guests[j].state!="queue":continue
		var other:Vector2=guests[j].pos
		var separation:=next.distance_squared_to(other)
		if separation<ENTRY_SPACING_SQ and separation<pos.distance_squared_to(other):
			return pos
	return next


# Compact by moving to a neighbouring vacant square instead of assigning
# every waiting guest a different row/side at once. Queue seat allocation is
# still driven by arrival order. Claims are visual-only authority state and
# never add network fields; actual positions already replicate.
static func earlier_queue_slots(slot:int)->Array[int]:
	var out:Array[int]=[]
	if slot<=0:return out
	if slot<=2:return [slot-1]
	var local: int=(slot-2)%9
	if slot>=11:out.append(slot-9) # Same column one row nearer the entrance.
	if local>0:out.append(slot-local if local<=2 else slot-2)
	return out


func queue_claims(s) -> Dictionary:
	var occupied := {}
	for index in queue_targets.keys():
		if index>=s.guests.size() or s.guests[index].state!="queue":
			queue_targets.erase(index)
		else:
			occupied[queue_targets[index]]=index
	return occupied


func advance_queue(s,index:int,claims:Dictionary,dt:float)->void:
	var g:Dictionary=s.guests[index]
	if not queue_targets.has(index):return
	var slot:int=queue_targets[index]
	var goal:=queue_slot(slot)
	if g.pos.is_equal_approx(goal):
		for earlier in earlier_queue_slots(slot):
			if claims.has(earlier):continue
			claims.erase(slot)
			claims[earlier]=index
			queue_targets[index]=earlier
			goal=queue_slot(earlier)
			break
	g.pos=queue_move(s.guests,index,goal,dt)


# State-derived (no new save/wire fields): count each outstanding customer's
# demand, including the genuine walk/queue before they can order. Guests who
# are eating or leaving are not pending service, but still own their seats.
func _can_arrive(s) -> bool:
	if s.mode == "practice":
		return true
	var capacity:=0
	for table in seat_paths:
		if not seat_paths[table].is_empty():
			capacity+=1
	if pickup_station>=0:
		capacity+=1
	var target:=Day.service_target(s,capacity)
	var demand:=0
	var queued:=0
	var greeting:=0
	for g in s.guests:
		if g.state in ["queue","enter","order","wait"]:
			demand+=1
		if g.state=="queue":
			queued+=1
		if g.state in ["enter","order"]:
			greeting+=1
	var next_size:=_party_size(s)
	# Indivisible families may exceed the normal target only when alone.
	# Never pile up a second waiting party while real seating is blocked.
	if demand==0:
		return true
	return queued==0 and demand+next_size<=target and (demand<2 or greeting==0)


func tick(s, dt, finishing_wash:=false):
	s.elapsed += dt
	s.next -= dt
	var admitting:bool=_can_arrive(s)
	if admitting:
		_reserve_booking(s)
	else:
		s.reserved_table=-1
	if s.spawned < s.total and s.next <= 0 and admitting:
		arrive(s)
	var done = 0
	var protected_group := -1
	var merges := entrance_merges(s.guests)
	var claims:=queue_claims(s)
	var exterior_busy:bool=s.guests.any(func(g):return g.state=="enter" and g.step<0)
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
				if not exterior_busy:
					advance_queue(s,i,claims,dt)
				g.left -= dt
				if g.left <= 0 and s.mode != "practice":
					miss(s, g)
				continue
		var m = s.stations[_station(g)]
		if g.state in ["enter", "leave"]:
			var path: Array = _route(g)
			if g.step < 0:
				if g.state == "enter":
					exterior_busy=true
					if g.step==-2:
						var row:=roundi(g.pos.y*100)
						if not merges.has(row):merges[row]=i
						if merges[row]!=i:continue
					# Walk the central approach from the queue, avoiding terrace furniture.
					var exterior_goal := Vector2(0,g.pos.y) if g.step == -2 else Vector2(0,5)
					g.pos = entrance_move(s.guests,i,exterior_goal,dt)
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
			g.pos = entrance_move(s.guests,i,goal,dt) if g.state=="enter" else g.pos.move_toward(goal,dt*2.6)
			if g.pos == goal:
				g.step += 1 if g.state == "enter" else -1
				if g.step >= path.size():
					g.step = path.size() - 1
					g.state = "order"
					g.left = Day.order_patience(s)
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
			queue_targets.clear()
			s.next = 0
		elif not finishing_wash:
			Day.finish(s)
