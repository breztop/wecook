extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
var errors = 0
var state


func _init():
	state = Rules.new(1, "practice").s
	for trial in ["stack", "burger", "bisque"]:
		run_line(trial)
	print("Production lines: ", errors, " failures")
	quit(int(errors > 0))


func add(kind, x, y, rot = 1):
	var machine = Rules.Layout.machine(kind, Vector2i(x, y), rot)
	state.stations.append(machine)
	return machine


func run_line(dish):
	state.stations = []
	state.stock = 6
	if dish == "bisque":
		add("redfruit", -4, 0)
		add("grab", -3, 0)
		add("stove", -2, 0)
		add("portion", -1, 0)
	else:
		add("raw", -6, 0)
		add("grab", -5, 0)
		add("grill", -4, 0)
		add("grab", -3, 0)
		add("combine", -2, 0)
		add("bun", -2, -2, 0)
		add("grab", -2, -1, 0)
		add("belt", -1, 0)
	if dish != "stack":
		add("combine", 0, 0)
		add("rack", 0, -2, 0)
		add("grab", 0, -1, 0)
	var end = add("counter", 0 if dish == "stack" else 1, 0)
	var count = 0
	for i in 250:
		Rules.Cooking.tick(state, [], .2)
		Rules.Automation.step(state)
		if end.item != "":
			if end.item != dish:
				printerr("Unexpected ", end.item, " for ", dish)
				errors += 1
				return
			Rules.Cooking.extract(state, end)
			count += 1
			if count == 4:
				return
	errors += 1
	printerr("Production stalled on ", dish, " at ", count)
