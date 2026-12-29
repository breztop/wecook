extends SceneTree
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const Layout := preload("res://modes/restaurant/building/layout.gd")
const Map := preload("res://modes/restaurant/levels/corner.gd")
const Cook := preload("res://modes/restaurant/rules/cooking.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	for venue in 6:
		for cuisine in Rules.Menu.Book.FAMILIES.size():
			for seed in [21]:
				var stations := Layout.make(venue, cuisine, seed)
				var ready := stations.filter(func(m): return m.get("pickup", false))
				check(ready.size() == 1 and Map.accessible(stations, Layout.SPAWNS), "new layout accessible with pickup %d/%d/%d" % [venue, cuisine, seed])
				if ready.size() != 1:
					continue
				check(not Map.pickup_route(Map.routes(stations), ready[0]).is_empty(), "pickup has a standing route")
	var rules := Rules.new(1, "career", 0, 0, 0, 3)
	var s := rules.s
	check(rules.advance([Vector2i(0, -2)]) == "开始营业", "actual restaurant opens")
	# The fourth day-one arrival is the single takeaway type.
	s.spawned = 3
	s.total = 4
	rules.customers.arrive(s)
	var g: Dictionary = s.guests[0]
	var pickup: int = g.pickup
	check(g.type == "外带" and pickup >= 0 and g.table == -1, "takeaway has no dining seat")
	for i in 300:
		rules.customers.tick(s, .1)
		if g.state == "order":
			break
	check(g.state == "order", "walked to actual pickup")
	var start_stock: int = s.stock
	check(rules.use(0, pickup) == "已点餐", "takeaway order collected")
	s.hands[0] = "plate"
	check(rules.use(0, pickup) == "请核对订单" and s.hands[0] == "plate", "wrong order rejected")
	s.stock -= 1
	s.hands[0] = g.main
	check(rules.use(0, pickup) == "外带已交付", "takeaway handoff")
	check(s.served == 1 and s.stock == start_stock and s.stations[pickup].item == "" and s.income > 0, "paid once, clean plate returned, no dirty dish")
	check(Cook.simulate(s, s.stations[pickup], "").is_empty() and Cook.simulate(s, s.stations[pickup], "burger").is_empty(), "cannot automate away pickup order")
	for i in 300:
		rules.customers.tick(s, .1)
		if g.state == "done":
			break
	check(g.state == "done" and s.stations[pickup].guest == -1, "counter freed after customer leaves")
	# Day-one fifth arrival is a booked singleton; the reserved table stays
	# available for them without physically blocking other diners.
	rules = Rules.new(1, "career", 0, 0, 0, 3)
	s = rules.s
	rules.advance([Vector2i(0, -2)])
	s.spawned = 4
	s.total = 5
	s.next = 8.0
	rules.customers.tick(s, .1)
	var table: int = s.reserved_table
	check(table >= 0 and s.stations[table].guest == -1, "booking holds a real free table in advance")
	s.next = 0.0
	rules.customers.tick(s, .1)
	check(s.guests.size() == 1 and s.guests[0].type == "预约" and s.guests[0].table == table and s.reserved_table == -1, "reserved guest receives held table on arrival")
	print("front of house regression: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
	quit(int(failures != 0))
