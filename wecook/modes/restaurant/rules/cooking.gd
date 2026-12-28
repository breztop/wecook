extends RefCounted
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const HOLD = ["counter", "pass", "cold", "return", "combine"]
const HEAT = ["oven", "grill", "stove", "fryer"]
const SOUP = ["soup", "onionsoup", "mushsoup", "beefsoup"]


static func output(s, m, auto := false):
	if m.get("fire", false) or m.get("pickup", false):
		return ""
	if m.kind in Menu.sources:
		return m.kind
	if m.kind == "rack":
		return "plate" if s.stock > 0 else ""
	if m.kind == "drink":
		return "juice" if m.time <= 0 else ""
	if m.kind == "table" and m.item != "dirty":
		return ""
	if auto and Menu.processes.get(m.kind, {}).has(m.item):
		return ""
	return m.item


static func extract(s, m):
	if m.kind in Menu.sources:
		return
	if m.kind == "rack":
		s.stock -= 1
	elif m.kind == "drink":
		m.time = 5.0 / m.level
	elif m.units > 1:
		m.units -= 1
	else:
		m.item = ""
		m.time = 0.0
		m.units = 0


static func accepts(m, item):
	if item == "" or m.get("fire", false) or m.get("pickup", false):
		return false
	if m.kind == "rack":
		return item == "plate"
	if m.item != "":
		return (
			m.kind in ["counter", "combine", "pass"]
			and Menu.RECIPES.has(Menu.signature([m.item, item]))
		)
	return m.kind in HOLD or m.kind in Menu.Book.AUTO or Menu.processes.get(m.kind, {}).has(item)


static func put(s, m, item):
	if m.kind == "rack":
		s.stock += 1
		return
	m.item = item if m.item == "" else Menu.RECIPES[Menu.signature([m.item, item])]
	m.time = 0.0


static func work(m):
	if m.get("fire", false):
		return true
	return (
		(m.kind == "sink" and m.item == "dirty")
		or (m.kind == "board" and Menu.processes.board.has(m.item))
	)


static func tick(s, workers, dt):
	for i in s.stations.size():
		var m = s.stations[i]
		if m.kind == "drink":
			m.time = maxf(0, m.time - dt)
			continue
		if m.kind == "cleaner" and s.spills:
			m.time += dt
			if m.time >= 3:
				s.spills.pop_front()
				m.time = 0.0
		if m.get("fire", false):
			if workers.has(i):
				m.time += dt
				if m.time >= 2:
					m.fire = false
					m.time = 0.0
					m.item = ""
			continue
		var process = Menu.processes.get(m.kind, {})
		if process.has(m.item):
			if m.kind in ["sink", "board"] and not workers.has(i):
				continue
			m.time += dt * m.level * (1.25 if "oven" in s.events or s.get("daily", "") == "day_fuel" else 1.0)
			var duration = Menu.Book.TIMES[m.kind]
			if m.time >= duration:
				m.time -= duration
				m.item = process[m.item]
				if m.item in SOUP:
					m.units = 3
				if m.kind not in HEAT:
					m.time = 0.0
		elif m.kind in HEAT and m.item != "":
			m.time += dt
		if m.kind in HEAT and m.item != "" and not process.has(m.item) and m.item not in SOUP:
			if m.item == "burnt":
				if s.mode != "quick" and m.time >= 10:
					m.fire = true
					m.time = 0.0
			elif m.time >= Menu.BURN:
				m.item = "burnt"
				m.time = 0.0
			elif s.family == 1 and m.item in ["meat", "medium_meat"] and m.time >= 2:
				m.item = "well_meat" if m.time >= 4 else "medium_meat"
