extends SceneTree
const Layout := preload("res://modes/restaurant/building/layout.gd")
const Map := Layout.Map
const Menu := Layout.Menu
const Day := preload("res://modes/restaurant/rules/day.gd")
const Seed := preload("res://modes/restaurant/data/restaurant_seed.gd")
var errors := 0
func _initialize(): run.call_deferred()
func check(ok: bool, detail: String):
	if not ok:
		errors += 1
		if errors < 20: push_error(detail)
func shape(rows: Array) -> Array:
	var wall: Array = rows.filter(func(m): return m.kind in ["window","wall"]).map(func(m):return m.cell.x)
	wall.sort()
	return wall
func run():
	var start := Time.get_ticks_msec()
	var cases := 0
	for seed in [0,1,86753]:
		for venue in Layout.WALLS.size():
			for family in Menu.Book.FAMILIES.size():
				var first := Layout.make(venue,family,seed)
				var label := "%d/%d/%d"%[seed,venue,family]
				cases += 1
				check(not first.is_empty(),"generated "+label)
				if first.is_empty():continue
				var base: Array = Layout.WALLS[venue].duplicate()
				var mirror: Array = base.map(func(x):return -x)
				mirror.sort()
				check(shape(first)==base or shape(first)==mirror,"keeps selected venue "+label)
				check(Map.accessible(first,Layout.SPAWNS) and Layout.seats(first).size()==4,"all stations and seats reachable "+label)
				check(first.filter(func(m):return m.get("pickup",false)).size()==1,"pickup route "+label)
				for key in Menu.required(family):
					check(first.any(func(m):return m.kind==key),"missing "+key+" "+label)
				if seed==86753:
					seeded_global_noise()
					check(first==Layout.make(venue,family,seed),"exact reproducibility "+label)
	var signatures := {}
	for seed in 8:
		signatures[str(Layout.make(3,0,seed))]=true
	check(signatures.size()>=4,"different seeds produce different layouts")
	var s := {"seed":12345678,"day":4}
	var offers = Day.sample(s,["z","b","a","c","x","d"],3,99)
	seeded_global_noise()
	check(offers==Day.sample(s,["a","b","c","d","x","z"],3,99),"shop draws independent of list order or global RNG")
	check(Seed.digits("7x0-123456789")=="70123456","seed input eight digits")
	print("Seed flow: %d layouts, %d distinct sample layouts, %d ms, %d failures"%[cases,signatures.size(),Time.get_ticks_msec()-start,errors])
	quit(int(errors!=0))
func seeded_global_noise():
	for i in 13: randf()
