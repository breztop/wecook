extends SceneTree
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")


func _init():
	var errors = 0
	# Resource instantiation is covered by shared_art.gd, using the actual
	# visual factory instead of the legacy stand-alone model table.
	for seed_value in 66:
		var layout = seed_value % 6
		var family = (seed_value / 6 as int) % Menu.Book.FAMILIES.size()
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
	# New teaching venues also appear in the career allocator. Check them
	# against every family and both seeded orientations.
	var cases:=66
	for layout in range(6,Layout.NAMES.size()):
		for family in Menu.Book.FAMILIES.size():
			for seed_value in [0,1,101,808]:
				cases+=1
				var stations=Layout.make(layout,family,seed_value)
				var cells:=0
				for station in stations:cells+=Map.blocks(station).size()
				if stations.is_empty() or not Map.accessible(stations,Layout.SPAWNS) or Layout.seats(stations).size()!=4 or Map.occupied(stations).size()!=cells:
					errors+=1
					if errors<10:print("bad appended layout ",layout," / ",family," / ",seed_value)
	print(cases," additional layouts: ", errors, " failures")
	quit(int(errors > 0))
