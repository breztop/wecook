extends "res://tests/shared_duel_flow.gd"
## Actual capsule grid: compare complete cooking routes including active obstruction.
var checks:=0
var grid:=AStarGrid2D.new()
var legal:Dictionary={}
func tally(ok:bool,m:String)->void:
	checks+=1;check(ok,m)
func scan(room:Shared)->void:
	legal.clear()
	grid.region=Rect2i(-23,-9,47,19)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(-23,24):
		for z in range(-9,10):
			var cell:=Vector2i(x,z)
			var point:=Vector3(x*.59,0,z*.59)
			if pad_clear(room,point):
				legal[cell]=true
				grid.set_point_solid(cell,false)
			else:grid.set_point_solid(cell)
func approaches(room:Shared,id:StringName,team:int)->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	var station=room.stations[id]
	var cook=room.cooks[team]
	var original:Vector3=cook.position
	for cell:Vector2i in legal:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if station.horizontal_offset(at).length()>room.REACH:continue
		cook.position=at; cook.face((station.position-at).slide(Vector3.UP).normalized())
		if room.target_for(cook)==id:result.append(cell)
	cook.position=original
	return result
func route(room:Shared,team:int,stock:String,prep:String)->int:
	var prefix:="a_" if team==1 else "b_"
	var ids:Array[String]=[stock,prep,"plates",prep,"hatch"]
	var cost:Dictionary={}
	for c in approaches(room,StringName(prefix+ids[0]),team):cost[c]=0
	for id in ids.slice(1):
		var next:Dictionary={}
		for cell in approaches(room,StringName(prefix+id),team):
			for from:Vector2i in cost:
				var path:=grid.get_id_path(from,cell)
				if not path.is_empty():
					next[cell]=mini(next.get(cell,9999),cost[from]+path.size()-1)
		cost=next
		if cost.is_empty():return 9999
	return cost.values().min()
func _run()->void:
	var room:=_world()
	await physics_frame
	scan(room)
	var f1:=route(room,1,"fish","prep")
	var f2:=route(room,2,"fish","prep")
	var s1:=route(room,1,"shrimp","prep_2")
	var s2:=route(room,2,"shrimp","prep_2")
	tally(f1==f2 and s1==s2,"mirrored unobstructed routes")
	print("ARENA2 clear fish ",f1,"/",f2," shrimp ",s1,"/",s2)
	for team in [1,2]:
		var rival:int=3-team
		var sign_x:= -1.0 if team==1 else 1.0
		room.advance_work(31.0,{})
		var id:=room.DuelState.FACTORIES[rival-1]
		room.cooks[rival].position=room.stations[id].position+Vector3(0,0,1.1)
		tally(room.try_interact_result(rival,id)==Shared.UseResult.APPLIED,"actual rival takes factory crate")
		room.cooks[team].position=room.spawns[team].position
		room.cooks[rival].position=Vector3(sign_x*10.62,0,0)
		room.cooks[rival].face(Vector3(sign_x,0,0))
		await physics_frame
		tally(room.try_interact_result(rival,room.DuelState.PLACEMENTS[rival-1])==Shared.UseResult.APPLIED,"actual rival obstruction")
		room.refresh_world()
		await physics_frame
		scan(room)
		var fish:=route(room,team,"fish","prep")
		var shrimp:=route(room,team,"shrimp","prep_2")
		print("ARENA2 blocked P",team," fish ",fish," shrimp ",shrimp)
		tally(fish>f1 and shrimp>=s1 and fish<9999 and shrimp<9999,"interference preserves alternatives and cannot shorten routes")
		tally(not pad_clear(room,room.obstacles[0].position),"active crate solid")
		room.cooks[team].position=room.obstacles[0].position+Vector3(0,0,1.1)
		tally(room.try_interact_result(team,&"barrier_0")==Shared.UseResult.HOLD,"defender holds clear")
		var hold:Dictionary[int,StringName]={team:&"barrier_0"}
		room.advance_work(3.1,hold)
		await physics_frame
		scan(room)
		tally(route(room,team,"fish","prep")==f1,"clear restores route")
	print("ARENA2 ",checks," checks ",failures," failures")
	room.get_parent().free()
	quit(int(failures>0))
