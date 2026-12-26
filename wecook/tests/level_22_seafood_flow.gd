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

func _cut(stock:StringName,board:StringName,item:State.Item)->void:
	_use(stock)
	var s:=kitchen.state
	if stock in [&"fish",&"shrimp"]:
		var dirty:=Item.DIRTY_FISH if stock==&"fish" else Item.DIRTY_SHRIMP
		var clean:=Item.FISH if stock==&"fish" else Item.SHRIMP
		check(s.held_item(1)==dirty,"capture dirty "+stock)
		check(not s.can_use(1,board) and not s.can_use(1,&"stove"),"dirty food cannot bypass washing")
		_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
		check(s.held_item(1)==clean,"washed "+stock)
	_use(board,kitchen.state.rules.chop_time);_use(board)
	check(kitchen.state.held_item(1)==item,"chopped "+stock)
func _sushi(mask:int)->void:
	var s:=kitchen.state
	if mask&State.Recipe.RICE:
		_use(&"rice");_use(&"stove")
	var is_shrimp:bool=(mask&State.Recipe.SHRIMP)!=0
	_cut(&"shrimp" if is_shrimp else &"fish",&"prep",Item.CUT_SHRIMP if is_shrimp else Item.CUT_FISH)
	_use(&"plates")
	if mask&State.Recipe.CUCUMBER:
		_use(&"assembly")
		_cut(&"cucumber",&"prep",Item.CUT_CUCUMBER)
		_use(&"assembly");_use(&"assembly")
	if mask&State.Recipe.NORI:_use(&"nori")
	if mask&State.Recipe.RICE:
		kitchen.advance_work(maxf(0,s.rules.boil_time-s.slots[&"stove"].timer+.01),{})
		kitchen.refresh_world()
		check(s.slots[&"stove"].item==Item.POT_READY,"rice prepared")
		_use(&"stove")
	var held:=s.held_item(1)
	check(State.PLATE_MASK.get(held,0)==mask,"recipe mask correct: "+str(mask))
	_use(&"hatch")
func _run()->void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(21);game._start_shift(false)
	kitchen=game.kitchen;kitchen.set_physics_process(false)
	check(Catalog.NAMES[21]=="Harbor Sushi Market","catalog level22")
	check(kitchen.scene_file_path=="res://levels/level_22/kitchen.tscn","formal stage selected")
	check(kitchen.state.rules.duration==180.0 and kitchen.level_rules.recipes.size()==5,"five menu recipes and 180s")
	check(Item.SHRIMP_SUSHI_DISH==239 and Item.DIRTY_FISH==251 and Item.DIRTY_SHRIMP==252 and State.ITEM_NAMES.size()==State.Item.size(),"append only ID")
	check(kitchen.level_rules.validation_error().is_empty(),"rules validation")
	for prop in ["CargoCrate","FishingBasket"]:
		var blocker:=kitchen.get_node("World/Stations/"+prop) as StaticBody3D
		check(blocker!=null and blocker.is_in_group("food_blocker") and not blocker.has_node("ItemAnchor"),"occupied decorative table lacks placement anchor")
		check(not kitchen.flight._clear(blocker.position) and kitchen.flight._clear(kitchen.flight._floor(blocker.position)),"throw landing avoids occupied decorative table")
	for key in kitchen.stations:check(_accessible(key),"reachable "+key)
	check(await _walk_bridge(Vector3(-1.3,.025,.59),1.3),"player physically crosses both piers")
	kitchen.cooks[1].position=kitchen.spawns[1].position
	var s:=kitchen.state
	var other:=preload("res://levels/level_22/kitchen.tscn").instantiate() as Kitchen
	root.add_child(other);other.set_physics_process(false);other.start_shift(false,false)
	var sync:=preload("res://network/kitchen_sync.gd")
	var packet:=sync.new(kitchen).snapshot(1,1)
	check(packet.size()<=1200 and sync.new(other).apply(packet,1,0)==1 and other.state.slots[&"fish"].item==Item.DIRTY_FISH and other.state.slots[&"shrimp"].item==Item.DIRTY_SHRIMP,"dirty fish/shrimp snapshot round-trip")
	other.free()
	for ticket in s.rules.order_schedule.slice(0,5):
		kitchen.advance_work(maxf(0,ticket.x+.01-s.elapsed),{})
		_sushi(s.rules.recipes[ticket.y].components)
		check(s.served==ticket.y+1,"served recipe "+str(ticket.y))
	kitchen.advance_work(180.0,{})
	check(s.phase==State.Phase.FINISHED and s.served==5,"five actual dishes completed")
	print("HARBOR_SUSHI: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
