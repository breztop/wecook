extends RefCounted
const Day = preload("day.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")


static func price(s, kind):
	return maxi(1, Menu.SHOP.get(kind, 0) - s.discount - (3 if s.get("daily", "") == "day_purchase" else 0))


const RESEARCH_FEE := 15


static func copy_price(s, m: Dictionary) -> int:
	# Copying is available even if the blueprint is not on today's offer
	# list, and preserves useful upgrades. It still consumes real materials.
	return RESEARCH_FEE + price(s,m.kind)


static func _charge(s, amount: int) -> void:
	s.money -= amount
	s.cost += amount


static func place(s, kind, players, prototype: Dictionary = {}):
	var initial: Dictionary = Layout.machine(kind,Vector2i.ZERO,prototype.get("rot",0))
	if kind == "table" and s.mode != "quick":
		initial.detached = true
	if not prototype.is_empty():
		initial.level = prototype.level
		if prototype.has("filter"): initial.filter = prototype.filter
	var rotations: Array = [initial.rot]
	if prototype.is_empty() and Map.blocks(initial).size() > 1:
		rotations = [0,1,2,3]
	for z in range(-4, 5):
		for x in range(-6, 7):
			for rot in rotations:
				var m := initial.duplicate()
				m.cell = Vector2i(x,z)
				m.rot = rot
				if not Map.fits(s.stations,m) or Map.blocks(m).any(func(c):return players.has(c)):
					continue
				if Map.accessible(s.stations+[m],players):
					s.stations.append(m)
					s.revision += 1
					return true
	return false


static func _sale_allowed(s, id: int) -> String:
	var m: Dictionary = s.stations[id]
	var remaining: Array = s.stations.duplicate()
	remaining.remove_at(id)
	var necessary: Array = Menu.required(s.family)+["counter","rack","trash"]
	if m.kind in necessary and not remaining.any(func(x):return x.kind==m.kind):
		return "保留最后一件必要设备"
	if m.kind in ["sink","washer"] and not remaining.any(func(x):return x.kind in ["sink","washer"]):
		return "保留至少一件洗盘设备"
	if m.kind in ["table","chair"] and not Layout.seats(s.stations).is_empty() and Layout.seats(remaining).is_empty():
		return "保留至少一个可用座位"
	return ""


static func buy(s, kind, players,kitchen):
	if s.phase != "prep" or s.paused or not s.offers.has(kind) or not Menu.SHOP.has(kind):
		return "今日未供应"
	var cost = price(s, kind)
	if s.money < cost:
		return "金币不足"
	if kind == "plates":
		kitchen.add_stock(s,2)
		s.plates += 2
	elif not place(s, kind, players):
		return "没有合适的空位"
	_charge(s,cost)
	return "已购买"


static func manage(s, cmd, arg, id, players):
	if s.phase != "prep" or s.mode == "quick" or s.paused:
		return ""
	match cmd:
		"hold":
			if s.offers.has(arg):
				s.hold = "" if s.hold == arg else arg
				return "已更新保留项"
		"refresh":
			if s.money < 5:
				return "金币不足"
			s.roll += 1
			_charge(s,5)
			Day.refresh(s)
			return "供应已更新"
		"theme":
			if s.money < 10:
				return "金币不足"
			s.theme = (s.theme + 1) % 8
			_charge(s,10)
			s.revision += 1
			return Layout.TITLES[s.theme]
	if cmd == "discount":
		if not s.stations.any(func(x):return x.kind=="research"):
			return "请先购买研究台"
		if s.discount >= 4:
			return "折扣已达上限"
		if s.money < RESEARCH_FEE:
			return "研究需要 15 金币"
		_charge(s,RESEARCH_FEE)
		s.discount += 1
		return "研究完成"
	if id < 0 or id >= s.stations.size() or s.moving.any(func(x): return x >= 0):
		return "请放下家具并面向目标"
	var m = s.stations[id]
	if m.get("pickup", false):
		return "固定外带窗口"
	if cmd == "filter" and m.kind == "grab" and m.level > 1:
		var filters := Menu.filter_choices(s)
		m.filter = filters[(filters.find(m.get("filter", "")) + 1) % filters.size()]
		return "不过滤" if m.filter == "" else Menu.ITEMS[m.filter][0]
	if not Menu.SHOP.has(m.kind) or m.item != "":
		return "该设备无法操作"
	if cmd == "sell":
		var denied := _sale_allowed(s,id)
		if not denied.is_empty(): return denied
		# Net equipment expenditure is part of the profit ledger, including
		# the value recovered from this purchase.
		_charge(s,-floori(price(s,m.kind)*.5))
		s.stations.remove_at(id)
		s.revision += 1
		return "已回收"
	if not s.stations.any(func(x): return x.kind == "research"):
		return "请先购买研究台"
	var cost := copy_price(s,m) if cmd == "copy" else RESEARCH_FEE
	if s.money < cost:
		return ("复制需要 %d 金币" % cost) if cmd == "copy" else "研究需要 15 金币"
	match cmd:
		"upgrade":
			if m.level >= Menu.Book.UPGRADES.get(m.kind,1):
				return "无法继续升级"
			m.level += 1
			s.revision += 1
		"copy":
			if not place(s,m.kind,players,m):
				return "没有合适的空位"
		_:
			return ""
	_charge(s,cost)
	return "研究完成"
