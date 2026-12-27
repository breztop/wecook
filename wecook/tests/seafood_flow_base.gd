extends SceneTree
## Shared real-station interaction, walkability and bridge traversal checks.
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Item := State.Item
const Catalog := preload("res://levels/catalog.gd")
const Game := preload("res://game/game.gd")
var kitchen:Kitchen
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+label)

func _use(id:StringName,duration:=0.0,actor:=1)->void:
	var station:=kitchen.stations.get(id) as Kitchen.Station
	if not station:
		check(false,"Missing station "+id)
		return
	var cook:=kitchen.cooks[actor]
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var at:Vector3=station.position+dir*(station.reach_size.x*.5+.43 if absf(dir.x)>0 else station.reach_size.y*.5+.43)
		if not kitchen.flight._clear(at):continue
		cook.position=at; cook.face(-dir)
		if kitchen.target_for(cook)!=id:continue
		if kitchen.state.can_use(actor,id) and kitchen.try_interact(actor,id):
			if duration>0:kitchen.advance_work(duration+.001,{actor:id})
			kitchen.refresh_world()
			check(true,"Use "+id)
			return
	check(false,"Unreachable/invalid "+id)

func _walk_bridge(start:Vector3, end_x:float)->bool:
	var cook:=kitchen.cooks[1]
	cook.position=start
	cook.velocity=Vector3.ZERO
	await physics_frame
	for i in 240:
		kitchen.drive_actor(1,Vector2(1,0),1.0/60.0)
		if kitchen.fallen(1):return false
		if cook.position.x>=end_x:return true
	return false

func _accessible(id:StringName)->bool:
	# Evaluate a connected walkable tile graph from the middle of the deck.
	var spawn:Vector3=kitchen.spawns[1].position
	var start:=Vector2i(roundi((spawn.x-.017)/.295),roundi((spawn.z-.023)/.295))
	var queue:Array[Vector2i]=[start]
	var seen:Dictionary={start:true}
	var station:=kitchen.stations[id]
	var approach:Array[Vector3]=[]
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var at:Vector3=station.position+dir*(station.reach_size.x*.5+.43 if absf(dir.x)>0 else station.reach_size.y*.5+.43)
		if kitchen.flight._clear(at):approach.append(at)
	while not queue.is_empty():
		var cell:Vector2i=queue.pop_front()
		var pos:=Vector3(cell.x*.295+.017,0,cell.y*.295+.023)
		for at in approach:
			if at.distance_to(pos)<.32:return true
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=cell+step
			if seen.has(n):continue
			var location:=Vector3(n.x*.295+.017,0,n.y*.295+.023)
			if not kitchen.flight._clear(location):continue
			seen[n]=true;queue.append(n)
	return false
