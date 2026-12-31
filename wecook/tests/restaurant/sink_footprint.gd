extends SceneTree
const Game := preload("res://modes/restaurant/game/game.tscn")
const Map := preload("res://modes/restaurant/levels/corner.gd")
const Layout := preload("res://modes/restaurant/building/layout.gd")
var fails:=0
var checks:=0
func _initialize(): run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		fails+=1
		push_error(what)
func run():
	var game=Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"quick","chapter":1})
	game.set_physics_process(false)
	await process_frame
	var room=game.room
	var actual=game.rules.s.stations
	var sink_id=actual.find_custom(func(m):return m.kind=="sink")
	check(Map.occupied(actual).size()==actual.reduce(func(n,m):return n+Map.blocks(m).size(),0),"no overlaps in chapter one")
	check(Map.accessible(actual,Layout.SPAWNS),"chapter one passable")
	for rot in 4:
		var sink:=Layout.machine("sink",Vector2i.ZERO,rot)
		var blocks:=Map.blocks(sink)
		var built=room._build_station(sink,game.rules.s,[])
		var fixture=built.root.get_node("Visual")
		var bounds:AABB=fixture.transform*preload("res://kitchen/world/kitchen_item_view.gd").model_bounds(fixture)
		var cell_center:=Map.world(blocks[1])
		var min_x:=minf(0,cell_center.x)-.61
		var max_x:=maxf(0,cell_center.x)+.61
		var min_z:=minf(0,cell_center.z)-.61
		var max_z:=maxf(0,cell_center.z)+.61
		check(bounds.position.x>=min_x and bounds.end.x<=max_x and bounds.position.z>=min_z and bounds.end.z<=max_z,"visual matches footprint %d"%rot)
		check(built.root.find_children("*","CollisionShape3D",true,false).size()==2,"two collision cells")
		check(not Map.fits([sink],Layout.machine("counter",blocks[1])),"second cell cannot be occupied")
		var direction:Vector2i=Map.DIRECTIONS[rot]
		for cell in blocks:
			room.chefs[0].position=Map.world(cell+direction)
			room.chefs[0].facing=-Map.world(direction).normalized()
			check(room.aim(0,{"stations":[sink],"players":2,"moving":[-1,-1]}).id==0,"both cells target same sink")
		check(built.fixture.stream!=null and not built.fixture.stream.visible,"shared water effect")
		built.root.queue_free()
	var original=room.stations[sink_id]
	check(original.root.find_children("*","CollisionShape3D",true,false).size()==2,"actual gameplay room uses both collisions")
	print("Shared sink footprint: %d checks, %d failures"%[checks,fails])
	quit(int(fails!=0))
