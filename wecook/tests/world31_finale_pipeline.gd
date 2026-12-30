extends "res://tests/world27_cove_pipeline.gd"
var used_types:Dictionary={}
func phase_grid()->void:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	var missing:Array=[]
	for station in kitchen.stations.values():
		if station.visible and approaches[station.station_id].is_empty():missing.append(station.station_id)
	check(missing.is_empty(),"actual visible reachable targets")
	print("FINALE GRID time ",kitchen.state.elapsed," cells ",regions[1].size()," missing ",missing)

func grab(source:StringName,actor:int)->void:
	route_use(source,actor);route_use(&"rinse1",actor);route_use(&"rinse1",actor,State.RINSE_TIME);route_use(&"rinse1",actor)
func chop_item(actor:int)->void:
	route_use(&"cut1",actor,kitchen.state.rules.chop_time);route_use(&"cut1",actor)
func rack(_actor:int)->StringName:
	for id in [&"plates1",&"plates2",&"drain",&"drain_second"]:
		if kitchen.state.slots[id].stack>0:return id
	return &"plates1"
func plate_for(actor:int)->void:
	route_use(rack(actor),actor)
func wash_plates(actor:int)->void:
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",actor);check(kitchen.state.dirty_hands.get(actor,0)==n,"actual dirty stack")
	route_use(&"wash1",actor);route_use(&"wash1",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==6,"six plates preserved")
func serve_item(actor:int,index:int)->void:
	var held:=kitchen.state.held_item(actor)
	check(State.PLATE_MASK.get(held,0)==kitchen.state.rules.recipes[index].components,"exact canonical dish")
	while kitchen.state.matching_order(held)<0 and kitchen.state.elapsed<590:
		kitchen.advance_work(.25,{})
	var prior:=kitchen.state.served
	route_use(&"serve1" if actor==1 else &"serve2",actor)
	check(kitchen.state.served==prior+1,"real serving")
	if kitchen.state.served>prior:used_types[index]=true
	print("FINALE MEAL ",index," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
	if kitchen.state.awaiting_pickup>=2:wash_plates(actor)
func sashimi(actor:int,source:StringName,index:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	grab(source,actor);chop_item(actor)
	if kitchen.co_op and index==2:
		route_use(&"prepassembly1",actor)
		check(kitchen.state.slots[&"prepassembly1"].item==Item.CUT_FISH,"actual connected shared handoff")
		park_actor(actor,Vector3(-1.18,.025,-7.08))
		actor=3-actor
		route_use(&"prepassembly1",actor)
		check(kitchen.state.held_item(actor)==Item.CUT_FISH,"actual second actor receives fish once")
	plate_for(actor);serve_item(actor,index)
func steam(actor:int,source:StringName,index:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	grab(source,actor)
	if index==0:chop_item(actor)
	route_use(&"steam1",actor);plate_for(actor)
	var slot:State.Slot=kitchen.state.slots[&"steam1"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.01,{})
	route_use(&"steam1",actor);serve_item(actor,index)
func sushi(actor:int,index:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	route_use(&"rice",actor);route_use(&"ricecook1",actor)
	grab(&"catchshrimp" if index==6 else &"catchfish",actor);chop_item(actor);plate_for(actor)
	if index==4:route_use(&"nori",actor)
	var s:State.Slot=kitchen.state.slots[&"ricecook1"]
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-s.timer)+.01,{})
	route_use(&"ricecook1",actor);serve_item(actor,index)
func tomato_pasta(actor:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	route_use(&"tomato",actor);chop_item(actor);route_use(&"pan1",actor)
	route_use(&"pasta",actor);route_use(&"pot1",actor)
	kitchen.advance_work(11.01,{})
	route_use(&"pan1",actor);route_use(&"transferc",actor);plate_for(actor);route_use(&"transferc",actor);route_use(&"transferb",actor)
	route_use(&"transferc",actor);route_use(&"pan1",actor);route_use(&"pot1",actor);route_use(&"transferb",actor);route_use(&"pot1",actor);route_use(&"transferb",actor)
	serve_item(actor,12)
func scallops(actor:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	route_use(&"scallop",actor);route_use(&"grill1",actor);plate_for(actor)
	var s:State.Slot=kitchen.state.slots[&"grill1"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(s)-s.timer)+.01,{})
	route_use(&"grill1",actor);serve_item(actor,8)
func squid(actor:int)->void:
	if kitchen.co_op:park_actor(3-actor,Vector3(1.18 if actor==1 else -1.18,.025,-7.08))
	route_use(&"squid",actor);chop_item(actor);route_use(&"grill1",actor);plate_for(actor)
	var s:State.Slot=kitchen.state.slots[&"grill1"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(s)-s.timer)+.01,{})
	route_use(&"grill1",actor);serve_item(actor,9)
func finale_wait(at:float)->void:
	kitchen.advance_work(maxf(0.0,at-kitchen.state.elapsed),{});kitchen.refresh_world()
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(27));active_game._select_level(27);active_game._start_shift(true);kitchen=active_game.kitchen
	for duo in [false,true]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame;used_types.clear()
		phase_grid();var a:=1;var b:=2 if duo else 1
		sashimi(a,&"beachfishc",2)
		sashimi(b,&"beachshrimpb",3)
		steam(a,&"beachcrabb",0)
		if kitchen.state.elapsed<125:steam(b,&"beachlobsterb",1)
		if kitchen.state.awaiting_pickup>0:wash_plates(a)
		finale_wait(182.1);phase_grid()
		sushi(a,4);sushi(b,6)
		if kitchen.state.elapsed<278:sushi(a,4)
		if kitchen.state.awaiting_pickup>0:wash_plates(a)
		finale_wait(330.1);phase_grid()
		tomato_pasta(a);squid(b);scallops(a)
		if kitchen.state.elapsed<530:tomato_pasta(b)
		if kitchen.state.awaiting_pickup>0:wash_plates(a)
		finale_wait(600.1)
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=8 and kitchen.state.clean_plates==6,"complete full shift minimum and plate conservation")
		print("FINALE FULL duo ",duo," served ",kitchen.state.served," wash ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," score ",kitchen.state.score," stars ",kitchen.state.stars()," types ",used_types," time ",kitchen.state.elapsed)
	active_game.queue_free();await process_frame;print("FINALE PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
