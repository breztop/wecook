extends "res://tests/world27_cove_pipeline.gd"
const RAW:=[Item.LOBSTER_RAW,Item.CUT_SHRIMP]
const DISH:=[Item.STEAMED_LOBSTER_DISH,Item.SHRIMP_PLATE]
var baseline:=false

func audit()->void:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	var missing:Array=[]
	for id in approaches:
		if approaches[id].is_empty():missing.append(id)
	var p2:=kitchen.spawns[2].position
	check(missing.is_empty() and regions[1].has(Vector2i(roundi(p2.x/.59),roundi(p2.z/.59))),"both players all real stations reachable")
	check(not kitchen.motion.support(Vector3(-2.95,0,2.95)),"original unsafe water")
	var routes:Array=[chain_steps([&"catchlobster",&"rinse",&"steam",&"plates",&"steam",&"hatch"]),chain_steps([&"catchshrimp",&"rinse",&"prep2",&"plates",&"hatch"]),chain_steps([&"returns",&"sink",&"drain",&"hatch"])]
	check(regions[1].size()==241 and approaches.size()==21 and routes==[40,48,7],"unchanged original station count, reachable cells, routes and wash path")
	print("SHIPYARD AUDIT cells ",regions[1].size()," stations ",approaches.size()," route steps ",routes," missing ",missing)
	for id in [&"catchlobster",&"catchshrimp"]:
		var st=kitchen.stations[id]
		var mesh:Mesh=st.selection.mesh
		var area:=0.0;var f:=mesh.get_faces()
		for j in range(0,f.size(),3):
			var a:=Vector2(f[j].x,f[j].z);var b:=Vector2(f[j+1].x,f[j+1].z);var c:=Vector2(f[j+2].x,f[j+2].z);area+=absf((b-a).cross(c-a))*.5
		print("SHIPYARD outline ",id," ",area)
		if not baseline:
			check(mesh is ArrayMesh and area<2.0,"actual thin perimeter")
			st.render_slot(kitchen.state,1)
			check(st.selection.visible and not st.title.visible,"one selected focus label")
			st.render_slot(kitchen.state,0);check(not st.selection.visible,"unselected focus hidden")

func setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	audit()

func prep(recipe:int,actor:int)->void:
	var dirty:=Item.DIRTY_LOBSTER if recipe==0 else Item.DIRTY_SHRIMP
	route_use(&"catchlobster" if recipe==0 else &"catchshrimp",actor)
	check(kitchen.state.held_item(actor)==dirty and not kitchen.state.can_use(actor,&"steam") and not kitchen.state.can_use(actor,&"prep2"),"live catch cannot skip rinse")
	route_use(&"rinse",actor);route_use(&"rinse",actor,State.RINSE_TIME);route_use(&"rinse",actor)
	if recipe==1:
		route_use(&"prep2",actor,kitchen.state.rules.chop_time);route_use(&"prep2",actor)
	check(kitchen.state.held_item(actor)==RAW[recipe],"real clean prepared seafood")

func shipyard_wash(actor:int)->void:
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",actor);check(kitchen.state.dirty_hands[actor]==n,"actual returned stack")
	route_use(&"sink",actor);route_use(&"sink",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"four restored real plates")
	check(kitchen.state.drained_plates>0,"wash feeds drain")

func meal(recipe:int,duo:bool)->void:
	prep(recipe,1)
	if duo:
		var table:=&"socketa" if recipe==0 else &"socketc"
		route_use(table,1);park_actor(1,Vector3(-6.49,.025,1.77))
		route_use(table,2);check(kitchen.state.held_item(2)==RAW[recipe],"real shared handoff")
	var cook:=2 if duo else 1
	var plate:=&"plates" if kitchen.state.slots[&"plates"].stack>0 else &"drain"
	if recipe==0:
		route_use(&"steam",cook)
		var src:State.Slot=kitchen.state.slots[&"steam"]
		kitchen.advance_work(maxf(0,kitchen.state.heat_time(src)-src.timer)+.025,{})
		kitchen.refresh_world()
		check(src.item==Item.HOT_STEAMED_LOBSTER,"actual cooked lobster")
		if plate==&"drain":
			if not baseline:check(kitchen.call("_shipyard_tip",cook)==tr("Take a plate beside the sink"),"empty rack and real washed plate at drain")
			active_game._refresh_hud();await snap("drain")
		route_use(plate,cook);route_use(&"steam",cook)
	else:
		if plate==&"drain" and not baseline:check(kitchen.call("_shipyard_tip",cook)==tr("Take a plate beside the sink"),"clean shrimp combines with actual drain plate")
		route_use(plate,cook)
	check(kitchen.state.held_item(cook)==DISH[recipe],"actual dish")
	while kitchen.state.matching_order(DISH[recipe])<0 and kitchen.state.elapsed<kitchen.state.rules.duration-5:kitchen.advance_work(.25,{})
	var prior:=kitchen.state.served
	route_use(&"hatch" if recipe==0 else &"hatch2",cook)
	check(kitchen.state.served==prior+1,"actual service")
	if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>=4:shipyard_wash(cook)
	if duo:park_actor(2,Vector3(5.31,.025,1.18))
	print("SHIPYARD meal ",recipe," duo ",duo," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)

func rinse_conflict()->void:
	await setup(true)
	route_use(&"catchlobster",1);route_use(&"rinse",1)
	park_actor(1,Vector3(-6.49,.025,1.77))
	route_use(&"catchshrimp",2)
	check(kitchen.state.held_item(2)==Item.DIRTY_SHRIMP and not kitchen.state.can_use(2,&"rinse"),"actual occupied basin")
	check(kitchen.call("_shipyard_tip",2)==tr("Rinse occupied · stage seafood"),"advisory legal actual alternative")
	route_use(&"bencha",2)
	check(kitchen.state.slots[&"bencha"].item==Item.DIRTY_SHRIMP,"real stage with no rinse bypass")

func focus_pool()->void:
	var st=kitchen.stations[&"catchlobster"];var cells:Array=approaches[&"catchlobster"]
	var cell:Vector2i=cells[0];var cook=kitchen.cooks[1]
	cook.position=Vector3(cell.x*.59,.025,cell.y*.59);cook.face((st.position-cook.position).slide(Vector3.UP).normalized())
	kitchen.focused[1]=kitchen.target_for(cook);kitchen.refresh_world();active_game._refresh_hud()
	check(kitchen.focused[1]==&"catchlobster","actual pool focus")
	await snap("focus")

func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(25));active_game._select_level(25);active_game._start_shift(true);kitchen=active_game.kitchen
	await setup(true)
	check(Order.stop_for_id(25)==28 and kitchen.state.rules.duration==360 and not kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==14,"formal level29 original rules")
	await focus_pool()
	if "--measure" in args:active_game.queue_free();await process_frame;quit(int(failures>0));return
	if not baseline and "--visual" not in args:await rinse_conflict()
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await setup(duo)
		var count:=5 if "--visual" in args else 14
		for i in count:
			await meal(i%2,duo)
			if i<5:active_game._refresh_hud();await snap("meal_%02d"%i)
			if failures>0:break
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0:shipyard_wash(2 if duo else 1)
		print("SHIPYARD SERVICE duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
		check(kitchen.state.served==count and kitchen.state.clean_plates+kitchen.state.awaiting_pickup==4,"full intended service and conserved plates")
		if "--visual" not in args:
			kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.025,{})
			check(kitchen.state.stars()==3,"actual original star threshold")
	active_game.queue_free();await process_frame;print("SHIPYARD PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
