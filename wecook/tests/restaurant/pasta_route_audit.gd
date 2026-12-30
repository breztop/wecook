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
	var keys:Array=Menu.required_for([I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(6,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(2,-1),Vector2i(4,-2)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var handoff:Dictionary=stations.call("counter")[1];handoff.cell=Vector2i(pos.x*flip,pos.y)
			check(Map.fits(plan,handoff,plan.find(handoff)) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe handoff")
			var a:=dist(plan,stations.call("board")[0],handoff)
			var b:=dist(plan,stations.call("grill")[0],handoff)
			var c:=dist(plan,stations.call("counter")[0],handoff)
			var d:=dist(plan,stations.call("rack")[0],handoff)
			check(mini(mini(a,b),mini(c,d))>=0,"real reachable neighbor paths")
			results.append([a,b,c,d])
			print("PASTA ROUTE ",flip," ",pos," board ",a," grill ",b," pass ",c," rack ",d," total ",a+b+c+d)
		check(results==[[3,4,2,5],[0,1,3,6]],"actual source and grill paths reduced; total 14 to 10")
	print("PASTA ROUTE ",checks," checks ",errors," failures")
	quit(int(errors>0))
