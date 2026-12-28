extends SceneTree
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")


func _init():
	var errors = 0
	for list in [Menu.MACHINES, Menu.ITEMS]:
		for key in list:
			var file = preload("res://modes/restaurant/world/visuals.gd").MODELS[list[key][1]]
			if not ResourceLoader.exists(file):
				print("Missing ", file)
				errors += 1
	for seed_value in 1000:
		var layout = seed_value % 6
		var family = (seed_value / 6 as int) % 8
		var stations = Layout.make(layout, family, seed_value)
		var cells := 0
		for station in stations:
			cells += Map.blocks(station).size()
		if (
			stations.is_empty()
			or not Map.accessible(stations, Layout.SPAWNS)
			or Layout.seats(stations).size() != 4
			or Map.occupied(stations).size() != cells
		):
			errors += 1
			if errors < 10:
				print("bad layout ", layout, " / ", family, " / ", seed_value)
	print("1000 layouts + models: ", errors, " failures")
	quit(int(errors > 0))
