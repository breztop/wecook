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


const Sync:=preload("res://network/kitchen_sync.gd")
func _wash(source:StringName,dirty:State.Item,clean:State.Item)->void:
	var s:=kitchen.state
	_use(source)
	check(s.held_item(1)==dirty,"captured correct live item")
	check(not s.can_use(1,&"steam") and not s.can_use(1,&"soup") and not s.can_use(1,&"grill"),"dirty food cannot bypass rinsing")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	check(s.held_item(1)==clean,"washed clean item")
func _heat(appliance:StringName,raw:State.Item,hot:State.Item,dish:State.Item)->void:
	var s:=kitchen.state
	check(s.held_item(1)==raw,"raw item correct")
	_use(appliance)
	check(s.slots[appliance].item==raw and s.held_item(1)==Item.EMPTY,"raw item placed")
	kitchen.advance_work(s.heat_time(s.slots[appliance])+.001,{})
	kitchen.refresh_world()
	check(s.slots[appliance].item==hot,"heated correct food")
	_use(&"plates");_use(appliance)
	check(s.held_item(1)==dish,"plated correct dish")
	# Same-format local snapshot decodes each new verified item ID; no real network test.
	var other:=preload("res://levels/level_23/kitchen.tscn").instantiate() as Kitchen
	root.add_child(other)
	other.set_physics_process(false);other.start_shift(false,false)
	var host:=Sync.new(kitchen);var client:=Sync.new(other)
	var packet:=host.snapshot(1,1)
	check(packet.size()<=1200 and client.apply(packet,1,0)==1 and other.state.held_item(1)==dish,"snapshot carries newest plate")
	other.free()
	_use(&"hatch")
func _run()->void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(22);game._start_shift(false)
	kitchen=game.kitchen;kitchen.set_physics_process(false)
	var s:=kitchen.state
	check(Catalog.NAMES[22]=="Harbor Hot Kitchen","catalog level23")
	check(kitchen.scene_file_path=="res://levels/level_23/kitchen.tscn","formal stage selected")
	check(s.rules.duration==180.0 and s.rules.recipes.size()==4,"4 hot dishes; 180s")
	check(Item.SQUID_RAW==240 and Item.GRILLED_SQUID_DISH==250 and State.ITEM_NAMES.size()==State.Item.size(),"append only food IDs")
	check(State.Kind.SOUP==20 and State.Kind.SEAFOOD_GRILL==21,"append appliance kinds")
	check(s.rules.validation_error().is_empty(),"rules validation")
	for key in kitchen.stations:check(_accessible(key),"reachable "+key)
	check(await _walk_bridge(Vector3(-2.8,.025,-.59),-.7),"player physically crosses first bridge")
	check(await _walk_bridge(Vector3(3.05,.025,.59),5.3),"player physically crosses second bridge")
	kitchen.cooks[1].position=kitchen.spawns[1].position
	_wash(&"catch_lobster",Item.DIRTY_LOBSTER,Item.LOBSTER_RAW)
	check(not s.can_use(1,&"soup") and not s.can_use(1,&"grill"),"lobster has matching appliance only")
	_heat(&"steam",Item.LOBSTER_RAW,Item.HOT_STEAMED_LOBSTER,Item.STEAMED_LOBSTER_DISH)
	check(s.served==1,"lobster served")
	kitchen.advance_work(maxf(0,16.01-s.elapsed),{})
	_wash(&"catch_clam",Item.DIRTY_CLAM,Item.CLAM_RAW)
	_heat(&"soup",Item.CLAM_RAW,Item.HOT_CLAM_SOUP,Item.CLAM_SOUP_DISH)
	check(s.served==2,"clam soup served")
	kitchen.advance_work(maxf(0,36.01-s.elapsed),{})
	_use(&"scallop");_heat(&"grill",Item.SCALLOP_RAW,Item.HOT_GARLIC_SCALLOPS,Item.GARLIC_SCALLOPS_DISH)
	check(s.served==3,"garlic scallops served")
	kitchen.advance_work(maxf(0,54.01-s.elapsed),{})
	_use(&"squid");check(not s.can_use(1,&"grill"),"whole squid requires cutting")
	_use(&"prep",s.rules.chop_time);_use(&"prep")
	_heat(&"grill_2",Item.CUT_SQUID,Item.HOT_GRILLED_SQUID,Item.GRILLED_SQUID_DISH)
	check(s.served==4,"squid served")
	kitchen.advance_work(180.0,{})
	check(s.phase==State.Phase.FINISHED,"four dishes completed")
	check(kitchen.motion.support(Vector3(2.95,0,1.77))==null,"missing island tile is real water")
	kitchen.start_shift(false,false)
	kitchen.cooks[1].position=Vector3(2.95,.025,.59)
	for i in 60:
		kitchen.drive_actor(1,Vector2(0,1),1.0/60.0)
		if kitchen.fallen(1):break
	check(kitchen.fallen(1),"walking through real notch falls into sea")
	print("HARBOR_HOT: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
