extends SceneTree
# Real service tick and authored layout/route functions on a small restaurant.
const Service := preload("res://modes/restaurant/customers/service.gd")
const Layout := preload("res://modes/restaurant/building/layout.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func guest(first: int, size: int, left: float) -> Dictionary:
	return {"state": "queue", "first": first, "size": size, "left": left,
		"table": -1, "pos": Vector2(0, 5), "step": 0}


func scenario(left: float, outside_full: bool) -> Dictionary:
	var tables := [Layout.machine("table", Vector2i(-4, 2)),
		Layout.machine("table", Vector2i(-3, 2)), Layout.machine("table", Vector2i(3, 2))]
	tables[0].guest = 99
	if outside_full:
		tables[2].guest = 99
	return {"stations": tables, "guests": [guest(0, 2, left), guest(0, 2, left), guest(2, 1, 100.0)],
		"spawned": 3, "total": 3, "next": 10.0, "elapsed": 0.0, "rep": 5, "mode": "career"}


func _run() -> void:
	var service := Service.new()
	# Groups below reservation age may share available seats with later diners.
	var s := scenario(90.0, true)
	service.prepare(s)
	service.tick(s, .05)
	check(s.guests[0].state == "queue" and s.guests[2].table == 1, "young blocked group allows a fitting later guest")
	# Older party only protects its own viable cluster; another cluster may
	# serve a later guest while the protected cluster clears.
	s = scenario(79.0, false)
	service.prepare(s)
	var before := Service.queue_summary(s)
	check(before == Vector4i(2, 3, 0, 0), "summary counts parties and guests separately")
	service.tick(s, .05)
	check(s.guests[0].state == "queue" and s.guests[2].table == 2, "aged group protects one cluster only")
	s.stations[0].guest = -1
	service.tick(s, .05)
	check(s.guests[0].table == 0 and s.guests[1].table == 1, "old group seats when its cluster clears")
	# If no other cluster is available, priority holds both later arrivals
	# without evicting the occupant of the selected table.
	s = scenario(79.0, true)
	service.prepare(s)
	service.tick(s, .05)
	check(s.guests[2].state == "queue" and s.stations[0].guest == 99, "no forced eviction or blocked-cluster overtake")
	s.guests[0].state = "order"
	s.guests[1].state = "wait"
	check(Service.queue_summary(s) == Vector4i(1, 1, 1, 1), "HUD separates queue, order and serving")
	print("restaurant queue regression: ", "PASS" if failures == 0 else "FAIL (%s)" % failures)
	quit(int(failures != 0))
