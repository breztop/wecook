extends "res://tests/restaurant/shared_cooking.gd"
const Map:=Rules.Map
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func dist(rows:Array,a:Dictionary,b:Dictionary)->int:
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
		if Map.blocks(b).any(func(block):return Map.DIRECTIONS.any(func(d):return c+d==block)):return distances[c]
		for d in Map.DIRECTIONS:
			var n:Vector2i=c+d
			if Map.BOUNDS.has_point(n) and not taken.has(n) and not distances.has(n):
				distances[n]=distances[c]+1;todo.append(n)
	return -1
func run():
	var keys:Array=Menu.required_for([I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH])+["counter","counter","rack","sink","trash","board","tray","oven","dough","cheese","redfruit","rack"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(5,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(4,-1),Vector2i(4,-2)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var counters:Array=stations.call("counter")
			for i in 2:counters[i].cell=Vector2i(pos.x*flip*(-1 if i==0 else 1),pos.y)
			check(Map.fits(plan,counters[0],plan.find(counters[0])) and Map.fits(plan,counters[1],plan.find(counters[1])) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe staging")
			var total:=0
			for i in 2:
				var board:=dist(plan,stations.call("board")[i],counters[i])
				var oven:=dist(plan,stations.call("oven")[i],counters[i])
				var rack:=dist(plan,stations.call("rack")[i],counters[i])
				check(mini(mini(board,oven),rack)>=0,"all actual adjacent work positions reachable")
				total+=board+oven+rack
				print("PIZZA ROUTE ",flip," ",pos," side=",i," board ",board," oven ",oven," rack ",rack)
			results.append(total)
		check(results==[10,4],"both local prep/oven/rack handoff distances improved")
	print("PIZZA ROUTE ",checks," checks ",errors," failures")
	quit(int(errors>0))
