extends SceneTree
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Course = preload("res://modes/restaurant/data/tutorial_course.gd")
var errors := 0
var cases := 0
func _initialize(): run.call_deferred()
func check(ok: bool, detail: String):
	cases += 1
	if not ok:
		errors += 1
		if errors < 20: push_error(detail)

func run():
	for venue in range(1,Course.NAMES.size()):
		for seed in [0,1,2,4,101,86753,99999999,venue*101+101]:
			var keys := Layout.Menu.required_for(Course.DISHES[venue])+["counter","counter","rack","sink","trash"]
			if venue == 5: keys.append_array(["board","tray","oven","dough","cheese","redfruit","rack"])
			if venue == 8: keys.append("steam")
			if venue == 10: keys.append_array(["board","fryer"])
			var rows := Layout.make(venue,Course.FAMILY[venue],seed,Course.DISHES[venue])
			check(Layout.Map.accessible(rows,Layout.SPAWNS),"every station accessible")
			check(Layout.seats(rows).size()==(6 if venue == 5 else 4),"configured seats")
			check(rows==Layout._lesson(venue,keys,1) or rows==Layout._lesson(venue,keys,-1),"authored work zones, not fallback %d/%d"%[venue,seed])
			check(rows==Layout.make(venue,Course.FAMILY[venue],seed,Course.DISHES[venue]),"deterministic")
			for kind in keys:
				check(rows.filter(func(m):return m.kind==kind).size()==keys.count(kind),"station count "+kind)
			check(rows.filter(func(m):return m.kind=="decor").size()==1,"movable decoration")
	print("Lesson zones: %d checks, %d failures"%[cases,errors])
	quit(int(errors!=0))
