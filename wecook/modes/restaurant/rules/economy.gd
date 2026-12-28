extends RefCounted
const Day = preload("day.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")


static func price(s, kind):
	return maxi(1, Menu.SHOP.get(kind, 0) - s.discount - (3 if s.get("daily", "") == "day_purchase" else 0))


static func place(s, kind, players):
	for z in range(-4, 5):
		for x in range(-6, 7):
			var m = Layout.machine(kind, Vector2i(x, z))
			if kind == "table" and s.mode != "quick":
				m.detached = true
			if not Map.fits(s.stations, m) or Map.blocks(m).any(func(c): return players.has(c)):
				continue
			if Map.accessible(s.stations + [m], players):
				s.stations.append(m)
				s.revision += 1
				return true
	return false


static func buy(s, kind, players):
	if s.phase != "prep" or s.paused or not s.offers.has(kind) or not Menu.SHOP.has(kind):
		return "今日未供应"
	var cost = price(s, kind)
	if s.money < cost:
		return "金币不足"
	if kind == "plates":
		s.stock += 2
		s.plates += 2
	elif not place(s, kind, players):
		return "没有合适的空位"
	s.money -= cost
	s.cost += cost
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
			s.money -= 5
			s.cost += 5
			Day.refresh(s)
			return "供应已更新"
		"theme":
			if s.money < 10:
				return "金币不足"
			s.theme = (s.theme + 1) % 8
			s.money -= 10
			s.cost += 10
			s.revision += 1
			return Layout.TITLES[s.theme]
	if id < 0 or id >= s.stations.size() or s.moving.any(func(x): return x >= 0):
		return "请放下家具并面向目标"
	var m = s.stations[id]
	if m.get("pickup", false):
		return "固定外带窗口"
	if cmd == "filter" and m.kind == "grab" and m.level > 1:
		var filters = (
			["", "meat", "plate", "dirty", "burger", "deluxe", "medium_meat", "well_meat"]
			+ Menu.family(s.family)
		)
		m.filter = filters[(filters.find(m.get("filter", "")) + 1) % filters.size()]
		return "不过滤" if m.filter == "" else Menu.ITEMS[m.filter][0]
	if not Menu.SHOP.has(m.kind) or m.item != "":
		return "该设备无法操作"
	if cmd == "sell":
		if (
			m.kind in Menu.required(s.family) + ["counter", "table", "chair", "drink"]
			and s.stations.filter(func(x): return x.kind == m.kind).size() <= 1
		):
			return "保留最后一件必要设备"
		s.money += floori(price(s, m.kind) * .5)
		s.stations.remove_at(id)
		s.revision += 1
		return "已回收"
	if not s.stations.any(func(x): return x.kind == "research"):
		return "请先购买研究台"
	if s.money < 15:
		return "研究需要 15 金币"
	match cmd:
		"upgrade":
			if m.level >= Menu.Book.UPGRADES.get(m.kind, 1):
				return "无法继续升级"
			m.level += 1
		"copy":
			if not place(s, m.kind, players):
				return "没有合适的空位"
		"discount":
			if s.discount >= 4:
				return "折扣已达上限"
			s.discount += 1
		_:
			return ""
	s.money -= 15
	s.cost += 15
	s.revision += 1
	return "研究完成"
