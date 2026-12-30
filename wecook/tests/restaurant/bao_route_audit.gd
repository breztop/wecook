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
	var keys:Array=Menu.required_for([I.MANTOU_DISH,I.PORK_BAO_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(7,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(4,-1),Vector2i(4,-3)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var handoff:Dictionary=stations.call("counter")[1];handoff.cell=Vector2i(pos.x*flip,pos.y)
			check(Map.fits(plan,handoff,plan.find(handoff)) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe handoff")
			var a:=dist(plan,stations.call("board")[0],handoff)
			var b:=dist(plan,stations.call("steam")[0],handoff)
			var c:=dist(plan,stations.call("bao_form")[0],handoff)
			var d:=dist(plan,stations.call("rack")[0],handoff)
			check(mini(mini(a,b),mini(c,d))>=0,"all actual neighboring work positions reachable")
			results.append([a,b,c,d])
			print("BAO ROUTE ",flip," ",pos," board ",a," steam ",b," form ",c," rack ",d," total ",a+b+c+d)
		check(results==[[2,2,6,3],[0,0,4,1]],"actual work paths reduced from 13 to 5")
	print("BAO ROUTE ",checks," checks ",errors," failures")
	quit(int(errors>0))
