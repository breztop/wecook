extends SceneTree
const Stage = preload("res://assets/restaurant/stage/restaurant_stage.gd")
const Art = preload("res://modes/restaurant/world/station_art.gd")
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:
		fails+=1
		push_error(message)
func run():
	var art=Art.new()
	var signatures={}
	for i in Stage.TERRACES.size():
		var terrace=Stage.TERRACES[i].instantiate()
		root.add_child(terrace)
		var kinds=[]
		check(terrace.find_children("*","CollisionObject3D",true,false).is_empty(),"exterior cannot change collision")
		for prop in terrace.get_children():
			var bounds:AABB=prop.transform*preload("res://kitchen/world/kitchen_item_view.gd").model_bounds(prop)
			check(bounds.size.length()>.01,"actual mesh: "+str(prop.name))
			check(bounds.position.z>=5.54-.05,"does not intrude inside kitchen: "+str(prop.name))
			check(bounds.end.x<=-1.75 or bounds.position.x>=1.75,"clear entrance: "+str(prop.name))
			check(bounds.position.y>=-.27,"above grounding: "+str(prop.name))
			kinds.append(str(prop.name))
		signatures[str(kinds)]=true
		terrace.queue_free()
	check(signatures.size()==6,"six distinct terrace compositions")
	print("Restaurant terraces: %d checks, %d failures"%[checks,fails])
	quit(int(fails!=0))
