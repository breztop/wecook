extends "res://tests/restaurant/shared_cooking.gd"
const Map:=Rules.Map
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func distance(rows:Array,a:Dictionary,b:Dictionary)->int:
	var taken:=Map.occupied(rows)
	var todo:Array=[]
	var distances:Dictionary={}
	for d in Map.DIRECTIONS:
		var c:Vector2i=a.cell+d
		if Map.BOUNDS.has_point(c) and not taken.has(c):
			todo.append(c);distances[c]=0
	var index:=0
	while index<todo.size():
		var c:Vector2i=todo[index];index+=1
		if Map.DIRECTIONS.any(func(d):return c+d==b.cell):return distances[c]
		for d in Map.DIRECTIONS:
			var n:Vector2i=c+d
			if Map.BOUNDS.has_point(n) and not taken.has(n) and not distances.has(n):
				distances[n]=distances[c]+1;todo.append(n)
	return -1

func run():
	var keys:Array=Menu.required_for([I.BURGER_DISH,I.CHEESEBURGER_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(3,keys,flip)
		check(not rows.is_empty() and Map.accessible(rows,Rules.Layout.SPAWNS),"actual mirrored reachable layout")
		var grill:Dictionary=rows.filter(func(m):return m.kind=="grill")[0]
		var bin:Dictionary=rows.filter(func(m):return m.kind=="trash")[0]
		check(bin.cell==Vector2i(6*flip,-4),"new trash close to grill")
		var improved:=distance(rows,grill,bin)
		var old_rows:Array=rows.duplicate(true)
		var old_grill:Dictionary=old_rows.filter(func(m):return m.kind=="grill")[0]
		var old_bin:Dictionary=old_rows.filter(func(m):return m.kind=="trash")[0]
		old_bin.cell=Vector2i(-6*flip,-2)
		check(Map.accessible(old_rows,Rules.Layout.SPAWNS),"baseline reachable layout")
		var previous:=distance(old_rows,old_grill,old_bin)
		check(improved>=0 and improved<previous,"burn recovery walking distance reduced")
		print("BURGER ROUTE mirror=",flip," old=",previous," new=",improved," round trip=",2*previous," -> ",2*improved)
	print("BURGER ROUTE ",checks," checks ",errors," failures")
	quit(int(errors>0))
