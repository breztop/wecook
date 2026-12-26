extends SceneTree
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
func _serve(steam:StringName,raw:State.Item,hot:State.Item,dish:State.Item,actor:=1)->void:
	var s:=kitchen.state
	check(s.held_item(actor)==raw,"prepared raw item")
	_use(steam,0.0,actor)
	kitchen.advance_work(s.rules.steam_time+.001,{})
	kitchen.refresh_world()
	check(s.slots[steam].item==hot,"steam complete")
	_use(&"plates",0.0,actor);_use(steam,0.0,actor)
	check(s.held_item(actor)==dish,"plate cooked food")
	_use(&"hatch",0.0,actor)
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
func _run()->void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(20);game._start_shift(false)
	kitchen=game.kitchen
	kitchen.set_physics_process(false)
	check(Catalog.NAMES[20]=="Morning Harbor","catalog level21")
	check(kitchen.scene_file_path=="res://levels/level_21/kitchen.tscn","real selection creates formal stage")
	check(kitchen.state.rules.duration==180.0 and kitchen.level_rules.recipes.size()==2,"180s and exactly 2 menu recipes")
	check(kitchen.level_rules.validation_error().is_empty(),"rules validation")
	for prop in ["CargoCrate","FishingBasket"]:
		var blocker:=kitchen.get_node("World/Stations/"+prop) as StaticBody3D
		check(blocker!=null and blocker.is_in_group("food_blocker") and not blocker.has_node("ItemAnchor"),"occupied decorative table lacks placement anchor")
		check(not kitchen.flight._clear(blocker.position) and kitchen.flight._clear(kitchen.flight._floor(blocker.position)),"throw landing avoids occupied decorative table")
	for key in kitchen.stations:check(_accessible(key),"reachable tile path "+key)
	var s:=kitchen.state
	_use(&"catch_crab")
	check(s.held_item(1)==Item.DIRTY_CRAB,"capture live crab")
	check(not s.can_use(1,&"prep") and not s.can_use(1,&"steam"),"dirty crab cannot bypass wash")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	check(s.held_item(1)==Item.CRAB,"clean crab")
	_use(&"prep",s.rules.chop_time);_use(&"prep")
	_serve(&"steam",Item.CUT_CRAB,Item.HOT_STEAMED_CRAB,Item.STEAMED_CRAB_DISH)
	check(s.served==1,"crab completed")
	# Wait only for the second ticket; do not speed up recipe/station rules.
	kitchen.advance_work(maxf(0,20.01-s.elapsed),{})
	_use(&"catch_lobster")
	check(s.held_item(1)==Item.DIRTY_LOBSTER,"capture lobster")
	check(not s.can_use(1,&"steam_2"),"dirty lobster cannot be steamed")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	_serve(&"steam_2",Item.LOBSTER_RAW,Item.HOT_STEAMED_LOBSTER,Item.STEAMED_LOBSTER_DISH)
	check(s.served==2,"lobster and crab both sold")
	# Complete shift early through the authentic timer, no scoring assertions.
	kitchen.advance_work(180.0,{})
	check(s.phase==State.Phase.FINISHED,"single player completes shift")
	game._restart()
	kitchen.set_physics_process(false)
	kitchen.start_shift(true,false)
	check(kitchen.actor_ids.size()==2 and kitchen.motion.support(kitchen.cooks[2].position)!=null,"2P spawn supported")
	_use(&"catch_crab",0.0,2)
	check(kitchen.state.held_item(2)==Item.DIRTY_CRAB,"player 2 can capture")
	print("MORNING_HARBOR: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
