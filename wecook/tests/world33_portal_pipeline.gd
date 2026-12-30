extends "res://tests/world27_cove_pipeline.gd"
const STARTS:=[Vector3(-4.13,.025,-1.77),Vector3(4.13,.025,-1.77),Vector3(-2.95,.025,1.77),Vector3(6.49,.025,2.95)]
const TOP:=[&"tomato",&"beef",&"mushroom",&"fish"]
const DISH:=[Item.TOMATO_PASTA_DISH,Item.BEEF_PASTA_DISH,Item.MUSHROOM_PASTA_DISH,Item.SEAFOOD_PASTA_DISH]
var sides:Array[Dictionary]=[]
var moves:=0
func side(p:Vector3)->int:return 0 if p.x<0 else 1
func setup_warp()->void:
	sides=[reachable(kitchen,kitchen.spawns[1].position),reachable(kitchen,kitchen.spawns[2].position)]
	# Do not budget a walk through the gate's triggering center as ordinary
	# flat-floor travel. Crossings use the physics-driven gate code below.
	for region in sides:
		for cell in region.keys():
			var point:=Vector3(cell.x*.59,.025,cell.y*.59)
			for gate in kitchen.motion.portals:
				if point.distance_to(gate)<.58:region.erase(cell);break
	regions[1]=sides[0].duplicate();regions[1].merge(sides[1]);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual target "+id)
	print("WARP GRID ",sides[0].size(),"/",sides[1].size()," stations ",kitchen.stations.size())
func walk_same(actor:int,at:Vector3)->bool:
	var cook=kitchen.cooks[actor];var old:Vector3=cook.position;var rg:=sides[side(old)]
	var seed:=Vector2i.ZERO;var best:=INF
	for cell in rg:
		var d:=Vector2(cell.x*.59,cell.y*.59).distance_to(Vector2(old.x,old.z))
		if d<best:best=d;seed=cell
	var dst:=Vector2i(roundi(at.x/.59),roundi(at.z/.59));var routes:=distances({seed:0},rg)
	if not routes.has(dst):return false
	cook.position=at;cook.velocity=Vector3.ZERO;kitchen.advance_work(maxf(.12,(routes[dst]*.59+best)/4.7),{});return true
func cross(actor:int,wanted:int)->bool:
	if side(kitchen.cooks[actor].position)==wanted:return true
	var i:=0 if wanted==1 else 1
	if kitchen.co_op and kitchen.cooks[3-actor].position.distance_to(kitchen.motion.portals[i^1])<1.3:i+=2
	if not walk_same(actor,STARTS[i]):check(false,"real gate approach");return false
	var cook=kitchen.cooks[actor];var entry:Vector3=kitchen.motion.portals[i];var dir:=Vector2(entry.x-cook.position.x,entry.z-cook.position.z).normalized();var held:=kitchen.state.held_item(actor)
	for tick in 90:
		kitchen.drive_actor(actor,dir,1.0/60);kitchen.advance_work(1.0/60,{})
		if side(cook.position)==wanted:
			cook.velocity=Vector3.ZERO;check(kitchen.state.held_item(actor)==held and kitchen.motion.support(cook.position)!=null,"actual cross preserves food");moves+=1;return true
		if tick%3==0:await physics_frame
	check(false,"actual gate crossing");return false
func use(id:StringName,a:int,hold:=0.0)->bool:
	var wanted:=side(kitchen.stations[id].position)
	if not await cross(a,wanted):return false
	regions[1]=sides[wanted];return route_use(id,a,hold)
func prep_stock(id:StringName,a:int,board:StringName)->void:
	await use(id,a);await use(board,a,kitchen.state.rules.chop_time);await use(board,a)
func warp_wash(a:int)->void:
	if kitchen.state.phase!=State.Phase.RUNNING:return
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	await use(&"returns",a);check(kitchen.state.dirty_hands.get(a,0)==n,"real dirty stack")
	await use(&"sink",a);await use(&"sink",a,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"four finite plates conserved")
func meal(index:int,a:int)->void:
	await use(&"pasta",a);await use(&"stove",a)
	await prep_stock(TOP[index],a,&"prep_2" if index==3 else &"prep");await use(&"pan",a)
	if index==3:
		await prep_stock(&"shrimp",a,&"prep_2");await use(&"pan_2",a)
	var rack:=&"plates" if kitchen.state.slots[&"plates"].stack>0 else &"drain"
	await use(rack,a)
	var s:State.Slot=kitchen.state.slots[&"stove"];kitchen.advance_work(maxf(0,kitchen.state.heat_time(s)-s.timer)+.012,{})
	await use(&"stove",a)
	var p:State.Slot=kitchen.state.slots[&"pan"];kitchen.advance_work(maxf(0,kitchen.state.heat_time(p)-p.timer)+.012,{})
	await use(&"pan",a)
	if index==3:
		var p2:State.Slot=kitchen.state.slots[&"pan_2"];kitchen.advance_work(maxf(0,kitchen.state.heat_time(p2)-p2.timer)+.012,{})
		await use(&"pan_2",a)
	check(kitchen.state.held_item(a)==DISH[index],"actual canonical pasta")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(DISH[index])<0 and kitchen.state.elapsed<365:kitchen.advance_work(.25,{})
	await use(&"hatch" if a==1 else &"hatch_2",a);check(kitchen.state.served==before+1,"actual meal served")
	if kitchen.state.awaiting_pickup>=2 and kitchen.state.phase==State.Phase.RUNNING:await warp_wash(a)
	print("WARP MEAL ",index," ",kitchen.state.elapsed," score ",kitchen.state.score)
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(29));active_game._select_level(29);active_game._start_shift(true);kitchen=active_game.kitchen
	for duo in [false,true]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame;setup_warp();moves=0
		var types:Dictionary={}
		while kitchen.state.elapsed<335 and failures==0 and kitchen.state.phase==State.Phase.RUNNING:
			var i:=-1
			for ticket in kitchen.state.orders:
				if ticket.expires_at-kitchen.state.elapsed>38:i=kitchen.state.rules.recipes.find(ticket.recipe);break
			if i<0:kitchen.advance_work(.5,{});continue
			var a:=2 if duo and kitchen.state.served%2 else 1
			await meal(i,a);types[i]=true
		if kitchen.state.awaiting_pickup>0 and kitchen.state.phase==State.Phase.RUNNING:await warp_wash(1)
		kitchen.advance_work(maxf(0,378.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=4 and kitchen.state.clean_plates+kitchen.state.awaiting_pickup+kitchen.state.in_sink==4 and types.size()==4,"full original shift and four types")
		print("WARP FULL duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," pending ",kitchen.state.awaiting_pickup," score ",kitchen.state.score," stars ",kitchen.state.stars()," physical portal crossings ",moves)
	active_game.queue_free();await process_frame;print("WARP PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
