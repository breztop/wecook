extends SceneTree
const Stage = preload("res://assets/restaurant/stage/restaurant_stage.tscn")
const Art = preload("res://modes/restaurant/world/station_art.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Room = preload("res://modes/restaurant/world/dining_room.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)
func run():
	var stage=Stage.instantiate()
	root.add_child(stage)
	var bounds=Art.new()
	for venue in 6:
		stage.configure(venue,venue)
		var apron=stage.art.get_node("QueueApron")
		var street=stage.art.get_node("Street")
		var walk=Rect2(Vector2(apron.position.x,apron.position.z)-apron.mesh.size*.5,apron.mesh.size)
		var road=Rect2(Vector2(street.position.x,street.position.z)-street.mesh.size*.5,street.mesh.size)
		check(not walk.intersects(road),"road separated from plaza")
		check(stage.art.find_children("*","CollisionObject3D",true,false).is_empty(),"art does not obstruct")
		for i in range(2,32):
			var feet=Room.guest_world(Service.queue_slot(i))
			var at=Vector2(feet.x,feet.z)
			check(walk.grow(-.24).has_point(at) and not road.has_point(at),"all queue feet on pedestrian paving")
			check(absf(feet.y-apron.position.y)<.01,"shoe height matches apron")
		for name in ["QueuePlanterWest","QueuePlanterEast"]:
			var plant=stage.art.find_child(name,true,false)
			check(plant!=null,"reused planter instantiated")
			var aabb:AABB=plant.transform*bounds._bounds(plant)
			check(aabb.end.x < -4.7 or aabb.position.x > 4.7,"all planting outside guest lanes")
			check(aabb.position.z>=8.7 and aabb.end.z<12.30,"within plaza, not street")
		await process_frame
	stage.queue_free()
	await process_frame
	print("Restaurant queue plaza: %d checks, %d failures"%[checks,failures])
	quit(int(failures!=0))
