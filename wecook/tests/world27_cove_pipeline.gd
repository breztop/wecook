extends "res://tests/world24_harbor_flow.gd"

const COVE_RAW:=[Item.CUT_FISH,Item.CUT_FISH,Item.CUT_CRAB,Item.SCALLOP_RAW]
const COVE_DISH:=[Item.FISH_PLATE,Item.STEAMED_FISH_DISH,Item.STEAMED_CRAB_DISH,Item.GARLIC_SCALLOPS_DISH]
const COVE_READY:=[Item.EMPTY,Item.HOT_STEAMED_FISH,Item.HOT_STEAMED_CRAB,Item.HOT_GARLIC_SCALLOPS]
var is_baseline:=false

func safe_cove(at:Vector3)->bool:
	if not kitchen.flight._clear(at):return false
	for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
		if not kitchen.motion.support(at+d):return false
	return true

func reachable(room:Kitchen,start:Vector3)->Dictionary:
	var origin:=Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue:Array[Vector2i]=[origin];var found:Dictionary={origin:true};var tested:Dictionary={origin:true}
	var i:=0
	while i<queue.size():
		var cell:=queue[i];i+=1
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next:Vector2i=cell+d
			if tested.has(next):continue
			tested[next]=true
			if safe_cove(Vector3(next.x*.59,.025,next.y*.59)):found[next]=true;queue.append(next)
	return found

func cove_audit()->Dictionary:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	var missing:Array=[];var overlaps:Array=[];var ids:=kitchen.stations.keys()
	for i in ids.size():
		if approaches[ids[i]].is_empty():missing.append(ids[i])
		for j in range(i+1,ids.size()):
			if kitchen.stations[ids[i]].position.distance_to(kitchen.stations[ids[j]].position)<.05:overlaps.append([ids[i],ids[j]])
	var raw:=[chain_steps([&"catchfish",&"rinse",&"prep",&"bench1"]),chain_steps([&"catchcrab",&"rinse",&"prep2",&"steam"])]
	var loop:=[chain_steps([&"bench1",&"platestock",&"bench1",&"hatch"]),chain_steps([&"steam",&"platestock",&"steam",&"hatch"])]
	var wash_route:=chain_steps([&"returns",&"sink",&"drain",&"hatch"])
	print("COVE AUDIT cells ",regions[1].size()," stations ",ids.size()," missing ",missing," overlaps ",overlaps," prep ",raw," plate ",loop," wash ",wash_route)
	return {"missing":missing,"overlaps":overlaps}

func prep_cove(recipe:int,actor:int)->void:
	if recipe==3:
		route_use(&"scallop",actor);check(kitchen.state.held_item(actor)==Item.SCALLOP_RAW,"actual shared scallop stock");return
	var crab:=recipe==2
	var dirty:=Item.DIRTY_CRAB if crab else Item.DIRTY_FISH;var clean:=Item.CRAB if crab else Item.FISH
	route_use(&"catchcrab" if crab else &"catchfish",actor)
	check(kitchen.state.held_item(actor)==dirty,"actual captured dirty seafood")
	check(not kitchen.state.can_use(actor,&"steam") and not kitchen.state.can_use(actor,&"prep"),"dirty catch cannot bypass rinse")
	route_use(&"rinse",actor);route_use(&"rinse",actor,State.RINSE_TIME);route_use(&"rinse",actor)
	check(kitchen.state.held_item(actor)==clean,"actual rinse")
	var board:=&"prep2" if crab else &"prep"
	route_use(board,actor,kitchen.state.rules.chop_time);route_use(board,actor)
	check(kitchen.state.held_item(actor)==COVE_RAW[recipe],"canonical actual cut seafood")

func cove_plate(actor:int)->void:
	route_use(&"drain" if kitchen.state.drained_plates>0 else &"platestock",actor)
	check(kitchen.state.held_item(actor)==Item.PLATE,"legal finite plate")

func cove_meal(recipe:int,duo:bool)->void:
	var src:=2 if duo and recipe==3 else 1
	var cook:=2 if duo else 1
	prep_cove(recipe,src)
	if duo and src!=cook:
		route_use(&"bench1",src)
		check(kitchen.state.slots[&"bench1"].item==COVE_RAW[recipe],"actual ingredient handoff staged")
		park_actor(src,Vector3(-5.31,.025,-2.36))
		route_use(&"bench1",cook)
		check(kitchen.state.held_item(cook)==COVE_RAW[recipe],"actual handoff collected once")
	if recipe==0:
		# Existing plate maker accepts sliced fish directly while held.
		route_use(&"platestock" if kitchen.state.clean_plates>kitchen.state.drained_plates else &"drain",cook)
	else:
		var id:=&"grill" if recipe==3 else &"steam"
		route_use(id,cook)
		check(kitchen.state.slots[id].item==COVE_RAW[recipe],"legal appliance loaded")
		cove_plate(cook)
		var slot:State.Slot=kitchen.state.slots[id]
		kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.025,{})
		kitchen.refresh_world()
		check(slot.item==COVE_READY[recipe],"actual cooked seafood")
		route_use(id,cook)
	check(kitchen.state.held_item(cook)==COVE_DISH[recipe],"exact dish")
	var before:=kitchen.state.served
	route_use(&"hatch",cook)
	check(kitchen.state.served==before+1,"real dish served")
	print("COVE MEAL ",recipe," duo ",duo," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
	if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>=2:
		cove_wash(cook)

func cove_wash(actor:int)->void:
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",actor)
	check(kitchen.state.held_item(actor)==Item.DIRTY_PLATES and kitchen.state.dirty_hands[actor]==n,"actual dirty stack")
	route_use(&"sink",actor);route_use(&"sink",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"actual four clean plates restored")

func cove_parallel()->void:
	# P1 processes a real crab, P2 loads grill scallop; both actual
	# appliances cook independently while the other chef works.
	prep_cove(2,1);route_use(&"bench1",1);park_actor(1,Vector3(-5.31,.025,-2.36))
	prep_cove(3,2);route_use(&"grill",2)
	route_use(&"bench1",2);route_use(&"steam",2)
	check(kitchen.state.slots[&"steam"].item==Item.CUT_CRAB and kitchen.state.slots[&"grill"].item in [Item.SCALLOP_RAW,Item.HOT_GARLIC_SCALLOPS],"two real independent appliances in flight")
	active_game._refresh_hud();await snap("parallel_heat")
	cove_plate(2)
	var first:State.Slot=kitchen.state.slots[&"grill"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(first)-first.timer)+.025,{})
	kitchen.refresh_world();check(first.item==Item.HOT_GARLIC_SCALLOPS,"actual grill cooked")
	check(String(kitchen.call("_cove_tip",2)).contains("烤架"),"earlier hot grill receives actual priority")
	route_use(&"grill",2)
	check(kitchen.state.held_item(2)==Item.GARLIC_SCALLOPS_DISH,"actual parallel scallops plated")
	while kitchen.state.matching_order(Item.GARLIC_SCALLOPS_DISH)<0 and kitchen.state.elapsed<200:kitchen.advance_work(.25,{})
	route_use(&"hatch",2)
	cove_plate(2)
	var second:State.Slot=kitchen.state.slots[&"steam"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(second)-second.timer)+.025,{})
	kitchen.refresh_world();check(second.item==Item.HOT_STEAMED_CRAB,"actual crab waits within unchanged burn grace")
	route_use(&"steam",2);check(kitchen.state.held_item(2)==Item.STEAMED_CRAB_DISH,"actual parallel crab")
	route_use(&"hatch",2)
	cove_wash(2);active_game._refresh_hud();await snap("parallel_washed")
	print("COVE PARALLEL actual crab and scallop, served ",kitchen.state.served," elapsed ",kitchen.state.elapsed)

func cove_focus()->void:
	for id in [&"catchfish",&"catchcrab"]:
		var station=kitchen.stations[id];var mesh:Mesh=station.selection.mesh
		check(mesh is ArrayMesh,"shared pool thin rim")
		var area:=0.0;var faces:=mesh.get_faces()
		for i in range(0,faces.size(),3):
			var a:=Vector2(faces[i].x,faces[i].z);var b:=Vector2(faces[i+1].x,faces[i+1].z);var c:=Vector2(faces[i+2].x,faces[i+2].z)
			area+=absf((b-a).cross(c-a))*.5
		check(area<2.0 and area>.3,"actual projected focus rim not filled pool")
		station.render_slot(kitchen.state,1)
		check(station.selection.visible and not station.title.visible and station.selection.position.y>=.48,"selected pool has one title and rim")
		station.render_slot(kitchen.state,0);check(not station.selection.visible,"unselected outline hidden")
		print("COVE focus ",id," actual projected area ",area)
	kitchen.cooks[1].position=Vector3(-5.31,.025,3.54);kitchen.cooks[1].face(Vector3.LEFT)
	kitchen.focused[1]=kitchen.target_for(kitchen.cooks[1]);kitchen.refresh_world()
	check(kitchen.focused[1]==&"catchcrab","actual user crab selection")
	active_game._refresh_hud();await snap("pool_focus")

func cove_ticket_priority()->void:
	await cove_setup(true)
	prep_cove(0,1)
	check(String(kitchen.call("_cove_tip",1)).contains("鱼刺身"),"first live fish sashimi advice")
	route_use(&"bench1",1);park_actor(1,Vector3(-5.31,.025,-2.36))
	route_use(&"bench1",2);route_use(&"platestock",2)
	check(kitchen.state.held_item(2)==Item.FISH_PLATE,"actual partner holds first committed dish")
	park_actor(2,Vector3(5.31,.025,1.18))
	prep_cove(1,1)
	while kitchen.state.elapsed<17.1:kitchen.advance_work(.25,{})
	check(String(kitchen.call("_cove_tip",1)).contains("蒸鱼"),"actual already committed sashimi does not consume next fish")
	check(kitchen.state.can_use(1,&"steam"),"next canonical action accepts cut fish")
	active_game._refresh_hud();await snap("fish_priority")
	route_use(&"steam",1);route_use(&"hatch",2)
	check(kitchen.state.served==1 and kitchen.state.slots[&"steam"].item!=Item.EMPTY,"real first dish served and second in process")

func cove_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	var result:=cove_audit()
	check(result.missing.is_empty() and result.overlaps.is_empty(),"actual accessible non-overlapping stations")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	is_baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(23));active_game._select_level(23);active_game._start_shift(true);kitchen=active_game.kitchen
	await cove_setup(true)
	check(Order.stop_for_id(23)==26 and kitchen.state.rules.duration==240.0 and not kitchen.state.rules.auto_plates,"formal world27 with real finite plates")
	if "--measure" in args:
		active_game.queue_free();await process_frame;quit(int(failures>0));return
	if not is_baseline:
		await cove_focus()
		await cove_ticket_priority()
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await cove_setup(duo)
		var count:int=4 if "--visual" in args else kitchen.state.rules.order_schedule.size()
		while kitchen.state.served<count:
			while kitchen.state.orders.is_empty() and kitchen.state.elapsed<kitchen.state.rules.duration-8:kitchen.advance_work(.25,{})
			if kitchen.state.orders.is_empty():break
			var recipe:=kitchen.state.rules.recipes.find(kitchen.state.orders[0].recipe)
			if not is_baseline and duo and kitchen.state.served==2:
				await cove_parallel()
				if failures>0:break
				continue
			var reserve:float=[15.,25.,26. if duo else 29.,13.][recipe]
			if kitchen.state.elapsed>kitchen.state.rules.duration-reserve:break
			var i:=kitchen.state.served
			cove_meal(recipe,duo)
			if failures>0:break
			if i<4:active_game._refresh_hud();await snap("dish_%d"%i)
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0 and kitchen.state.elapsed<kitchen.state.rules.duration-4:cove_wash(2 if duo else 1)
		print("COVE SERVICE duo ",duo," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," washed ",kitchen.state.plates_washed," stock ",kitchen.state.clean_plates)
		if "--visual" not in args:
			if kitchen.state.phase!=State.Phase.FINISHED:kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.01,{})
			check(kitchen.state.stars()>=1,"difficulty actually reachable")
			if not is_baseline:check(kitchen.state.served>=10 and kitchen.state.stars()>=2,"raised workload feasible")
			print("COVE FINAL duo ",duo," score ",kitchen.state.score," stars ",kitchen.state.stars()," missed ",kitchen.state.missed)
		check(kitchen.state.clean_plates+kitchen.state.dirty_plates==4,"actual conserved plates at end")
		if failures>0:break
	print("WORLD27 COVE PIPELINE ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
