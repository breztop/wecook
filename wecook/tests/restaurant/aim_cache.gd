extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Room = preload("res://modes/restaurant/world/dining_room.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
class MeasuredRoom extends Room:
	var scans := 0
	func _scan_aim(p: int,s: Dictionary) -> Dictionary:
		scans += 1
		return super._scan_aim(p,s)
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func reference(room,p,s):
	var chef = room.chefs[p]
	var dir = chef.facing
	var cell = Map.grid(chef.position+dir*1.08)
	var best = -1
	var score = INF
	for i in s.stations.size():
		var diff = Room._target_diff(chef.position,s.stations[i])
		var dot = diff.normalized().dot(dir)
		var rank = diff.length()-.85*dot
		if dot>.44 and diff.length()<1.73 and rank<score:
			score=rank
			best=i
	if best>=0 and p<s.players and s.moving[p]<0:
		cell=s.stations[best].cell
	return {"id":best,"cell":cell}
func run():
	var g=Game.instantiate()
	g.room.camera.free()
	g.room.spills.free()
	g.room.zone.free()
	g.room.free()
	g.room=MeasuredRoom.new()
	root.add_child(g)
	g.set_physics_process(false)
	g.begin(2,{"mode":"quick","chapter":6})
	g.command("advance")
	var s=g.rules.s
	var room=g.room
	# Exact legacy targeting across every tile, all four cardinal directions.
	for y in range(-4,5):
		for x in range(-6,7):
			room.chefs[0].position=Map.world(Vector2i(x,y))+Vector3(.13,0,.05)
			for dir in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
				room.chefs[0].face(dir)
				check(room.aim(0,s)==reference(room,0,s),"same target at %s %s"%[Vector2i(x,y),dir])
	# 240 idle frames, 2 players, three queries per frame (work/highlight/HUD).
	room._aim_cache.clear()
	room.scans=0
	for frame in 240:
		for p in 2:
			for query in 3:
				room.aim(p,s)
	check(room.scans==2,"1440 identical queries require just two scans")
	var original=room.aim(0,s)
	var changed=room.aim(0,s)
	changed.id=-999
	check(room.aim(0,s)==original,"caller overrides never mutate cache")
	room.chefs[0].position += Vector3(.1,0,0)
	room.aim(0,s)
	check(room.scans==3,"movement invalidates query")
	room.chefs[0].face(Vector3.BACK)
	room.aim(0,s)
	check(room.scans==4,"turn invalidates query")
	s.moving[0]=0
	check(room.aim(0,s)==reference(room,0,s) and room.scans==5,"furniture carry invalidates")
	s.moving[0]=-1
	s.revision+=1
	check(room.aim(0,s)==reference(room,0,s) and room.scans==6,"unrendered revision uses live state")
	room.rebuild(s)
	room.aim(0,s)
	check(room.scans==7,"new layout rebuild invalidates")
	room.aim(0,s)
	check(room.scans==7,"repeat in new layout uses cache")
	g.ui.update(s,g.contexts())
	check(g.ui.gameplay.players.size()==2 and g.ui.gameplay.players[0].paint_revision>0 and g.ui.gameplay.players[1].paint_revision>0,"actual shared cards cached")
	var previous: Array = g.ui.gameplay.players.map(func(card):return card.paint_revision)
	g.ui.update(s,g.contexts())
	check(g.ui.gameplay.players.map(func(card):return card.paint_revision)==previous,"identical HUD skips actual painting")
	g.rules.kitchen.set_hand(s,0,g.rules.Menu.I.PLATE)
	g.ui.update(s,g.contexts())
	check(g.ui.gameplay.players[0].paint_revision==previous[0]+1,"item change updates actual HUD once")
	check(g.ui.gameplay.players[0].get_node("HeldItem").text==g.context(0).held,"shared status label matches")
	g.ui.clear("test")
	check(not is_instance_valid(g.ui.gameplay),"new page cannot reuse stale cards")
	print("Restaurant aim cache: %d checks, %d failures; idle 1440 queries -> 2 scans"%[checks,failures])
	quit(int(failures>0))
