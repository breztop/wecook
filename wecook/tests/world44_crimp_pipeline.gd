extends "res://tests/world41_pork_pipeline.gd"
const ROLL_DISHES:=[Item.SCALLION_ROLL_DISH,Item.PORK_BAO_DISH,Item.BEEF_CARROT_BAO_DISH]
const ROLL_RAW:=[Item.RAW_SCALLION_ROLL,Item.RAW_PORK_BAO,Item.RAW_BEEF_CARROT_BAO]
const ROLL_HOT:=[Item.HOT_SCALLION_ROLL,Item.HOT_PORK_BAO,Item.HOT_BEEF_CARROT_BAO]
var presses:=0
func roll_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==300 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==12 and kitchen.state.rules.recipes.size()==3 and kitchen.state.rules.minimum_deliveries==4 and kitchen.state.rules.star_scores==Vector3i(1070,1550,2030) and kitchen.state.rules.crimp_required,"authored original 300s difficulty")
	print("ROLL GRID ",regions[1].size()," stations ",kitchen.stations.size()," approaches ",approaches[&"crimp"]," mixfill ",kitchen.stations[&"mixfill"].position)
func roll_focus_side(actor:int,side:int)->bool:
	var cook:=kitchen.cooks[actor];var station=kitchen.stations[&"crimp"]
	var origin:=Vector2i(roundi(cook.position.x/.59),roundi(cook.position.z/.59))
	var routes:=distances({origin:0},regions[1])
	var candidates:Array=approaches[&"crimp"].duplicate()
	candidates.sort_custom(func(a,b):return routes.get(a,100000)<routes.get(b,100000))
	for cell in candidates:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		var offset:Vector3=station.to_local(at)
		if side==1 and offset.z>=0 or side==2 and offset.z<=0 or absf(offset.z)<absf(offset.x):continue
		if not routes.has(cell) or kitchen.co_op and at.distance_to(kitchen.cooks[3-actor].position)<.65:continue
		cook.position=at;cook.face((station.position-at).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)!=&"crimp":continue
		kitchen.advance_work(maxf(.12,routes[cell]*.59/4.7),{})
		kitchen.focused[actor]=&"crimp";kitchen.refresh_world();active_game._refresh_hud()
		return true
	check(false,"actual north/south approach "+str(side));return false
func roll_press(actor:int,side:int,expected:int)->void:
	if not roll_focus_side(actor,side):return
	check(kitchen.state.resolve_hand(actor,&"crimp")==State.HandAction.CRIMP,"actual canonical crimp action")
	check(kitchen.try_interact_result(actor,&"crimp") in [Kitchen.UseResult.APPLIED,Kitchen.UseResult.UNCHANGED],"actual press input")
	kitchen.refresh_world();active_game._refresh_hud()
	var slot:State.Slot=kitchen.state.slots[&"crimp"]
	check(int(slot.timer)==expected and kitchen.stations[&"crimp"].crimp_machine.bits==expected,"actual authoritative press bits and lamps")
	presses+=1
func roll_fill(which:int,a:int)->void:
	var stocks:Array=[&"onion"] if which==0 else ([&"pork"] if which==1 else [&"beef",&"carrot"])
	var cuts:Array=[Item.CUT_SPRING_ONION] if which==0 else ([Item.CUT_PORK] if which==1 else [Item.CUT_BEEF,Item.CUT_CARROT])
	var board:=&"prep_onion" if which==0 else &"prep"
	for i in stocks.size():
		route_use(stocks[i],a);route_use(board,a,kitchen.state.rules.chop_time);route_use(board,a)
		check(kitchen.state.held_item(a)==cuts[i],"actual chopped filling")
		if which==2:route_use(&"mixfill",a)
	if which==2:
		check(kitchen.state.slots[&"mixfill"].item==Item.BEEF_FILL_UNMIXED,"actual pair")
		route_use(&"mixfill",a,kitchen.state.rules.mix_time);route_use(&"mixfill",a)
		check(kitchen.state.held_item(a)==Item.BEEF_FILL,"actual ready filling")
func roll_wrapper(p:int,q:int,proof:StringName,id:StringName)->void:
	route_use(proof,p);route_use(&"roll",p,State.BAO_ROLL_TIME);route_use(&"roll",p)
	check(kitchen.state.held_item(p)==Item.BAO_WRAPPER,"actual wrapper")
	if p!=q:
		route_use(&"bench_2",p);check(kitchen.state.slots[&"bench_2"].item==Item.BAO_WRAPPER,"actual shared wrapper")
		bun_clear(p,&"bench_2");route_use(&"bench_2",q);bun_handoffs+=1
	route_use(id,q)
func roll_shape(which:int,p:int,q:int,proof:StringName,steam:StringName)->void:
	var id:=&"form" if which==0 else &"crimp"
	roll_wrapper(p,q,proof,id);roll_fill(which,q);route_use(id,q)
	check(kitchen.state.slots[id].item==ROLL_RAW[which],"actual filled wrapper")
	if which==0:
		route_use(id,q,State.BAO_FORM_TIME);route_use(id,q)
	else:
		roll_press(q,2,2);roll_press(q,2,2)
		if p!=q:bun_clear(q,&"crimp")
		roll_press(p,1,3);route_use(id,p)
		q=p
	check(kitchen.state.held_item(q)==ROLL_RAW[which],"actual fully formed bun")
	route_use(steam,q);check(kitchen.state.slots[steam].item==ROLL_RAW[which],"actual raw steam load")
func roll_serve(which:int,a:int,steam:StringName)->void:
	route_use(&"plates",a);check(kitchen.state.held_item(a)==Item.PLATE and kitchen.state.clean_plates==3,"actual finite plate")
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world();check(slot.item==ROLL_HOT[which],"actual steamed recipe")
	route_use(steam,a);check(kitchen.state.held_item(a)==ROLL_DISHES[which],"actual plated recipe")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(ROLL_DISHES[which])<0 and kitchen.state.elapsed<295 and kitchen.state.phase==State.Phase.RUNNING:kitchen.advance_work(.25,{})
	route_use(&"hatch",a);check(kitchen.state.served==before+1 and kitchen.state.clean_plates==4 and kitchen.state.plates_washed==0 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0,"actual service and four plates")
	print("ROLL MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
func launch_roll()->void:
	root.size=Vector2i(1200,675)
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(40));active_game._select_level(40);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(40)==43 and kitchen.scene_file_path=="res://levels/level_41/kitchen.tscn" and kitchen.motion.decks.size()==1,"actual display44 central deck")
func _run()->void:
	await launch_roll()
	await roll_setup(true);bun_plate_limit()
	for duo in [false,true]:
		await roll_setup(duo);bun_handoffs=0;presses=0
		var p:=1;var q:=2 if duo else 1;var types:Dictionary={}
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<252 and failures==0 and kitchen.state.served<12:
			var i:=kitchen.state.served;var which:=i%3
			var proof:=&"proof1" if i%2==0 else &"proof2";var steam:=&"steam" if i%2==0 else &"steam_2"
			bun_prep(p,proof);roll_shape(which,p,q,proof,steam)
			if duo:bun_clear(p,&"hatch")
			roll_serve(which,q,steam);types[which]=true
		kitchen.advance_work(maxf(0,300.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=4 and types.size()==3 and kitchen.state.clean_plates==4 and kitchen.state.plates_washed==0 and kitchen.state.food_burned==0,"full original 300s all recipes and 4 minimum")
		print("ROLL FULL duo ",duo," served ",kitchen.state.served," score ",kitchen.state.score," stars ",kitchen.state.stars()," press ",presses," handoffs ",bun_handoffs)
	active_game.queue_free();await process_frame;print("ROLL PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
