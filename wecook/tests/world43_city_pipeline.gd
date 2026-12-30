extends "res://tests/world41_pork_pipeline.gd"
const CITY_DISHES:=[Item.GREEN_BAO_DISH,Item.BEEF_CARROT_BAO_DISH,Item.SHRIMP_BAO_DISH]
const CITY_RAW:=[Item.RAW_GREEN_BAO,Item.RAW_BEEF_CARROT_BAO,Item.RAW_SHRIMP_BAO]
const CITY_HOT:=[Item.HOT_GREEN_BAO,Item.HOT_BEEF_CARROT_BAO,Item.HOT_SHRIMP_BAO]
const CITY_FILL:=[Item.GREEN_FILL,Item.BEEF_FILL,Item.CUT_SHRIMP]
var mixed:=0
func city_fill(which:int,a:int)->void:
	var stock:Array=[&"bok",&"mush"] if which==0 else ([&"beef",&"carrot"] if which==1 else [&"shrimp"])
	var cut:Array=[Item.CUT_BOK_CHOY,Item.CUT_MUSHROOM] if which==0 else ([Item.CUT_BEEF,Item.CUT_CARROT] if which==1 else [Item.CUT_SHRIMP])
	var board:=&"prep" if which==0 else &"prep2"
	for i in stock.size():
		route_use(stock[i],a);route_use(board,a,kitchen.state.rules.chop_time);route_use(board,a)
		check(kitchen.state.held_item(a)==cut[i],"actual chopped ingredient "+str(stock[i]))
		if which<2:route_use(&"mixfill",a)
	if which<2:
		check(kitchen.state.slots[&"mixfill"].item==(Item.GREEN_FILL_UNMIXED if which==0 else Item.BEEF_FILL_UNMIXED),"actual paired filling")
		route_use(&"mixfill",a,kitchen.state.rules.mix_time);route_use(&"mixfill",a);mixed+=1
	check(kitchen.state.held_item(a)==CITY_FILL[which],"actual finished filling")
func city_shape(which:int,p:int,q:int,proof:StringName,steam:StringName)->void:
	route_use(proof,p);route_use(&"roll",p,State.BAO_ROLL_TIME);route_use(&"roll",p)
	check(kitchen.state.held_item(p)==Item.BAO_WRAPPER,"actual rolled wrapper")
	if p!=q:
		route_use(&"bench_2",p);check(kitchen.state.slots[&"bench_2"].item==Item.BAO_WRAPPER,"actual wrapper handoff")
		bun_clear(p,&"bench_2");route_use(&"bench_2",q);bun_handoffs+=1
	route_use(&"form",q);city_fill(which,q)
	route_use(&"form",q);route_use(&"form",q,State.BAO_FORM_TIME);route_use(&"form",q)
	check(kitchen.state.held_item(q)==CITY_RAW[which],"actual shaped recipe")
	route_use(steam,q);check(kitchen.state.slots[steam].item==CITY_RAW[which],"actual raw bun loaded")
func city_serve(which:int,a:int,steam:StringName)->void:
	route_use(&"plates",a);check(kitchen.state.held_item(a)==Item.PLATE and kitchen.state.clean_plates==3,"actual finite plate")
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world();check(slot.item==CITY_HOT[which],"actual steamed recipe")
	route_use(steam,a);check(kitchen.state.held_item(a)==CITY_DISHES[which],"actual plated recipe")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(CITY_DISHES[which])<0 and kitchen.state.elapsed<268 and kitchen.state.phase==State.Phase.RUNNING:kitchen.advance_work(.25,{})
	route_use(&"hatch",a);check(kitchen.state.served==before+1 and kitchen.state.clean_plates==4 and kitchen.state.plates_washed==0 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0,"actual service and four plates")
	print("CITY BUN MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
func city_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==270 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==11 and kitchen.state.rules.recipes.size()==3 and kitchen.state.rules.minimum_deliveries==3 and kitchen.state.rules.star_scores==Vector3i(1020,1475,1935),"original authored difficulty")
	print("CITY BUN GRID ",regions[1].size()," stations ",kitchen.stations.size()," mixfill ",kitchen.stations[&"mixfill"].position)
func city_plates()->void:
	for id in [&"bench_2",&"prep",&"prep2"]:
		route_use(&"plates",1);route_use(id,1);check(kitchen.state.slots[id].item==Item.PLATE,"actual stored blank plate")
	route_use(&"plates",1)
	check(kitchen.state.clean_plates==0 and kitchen.state.held_item(1)==Item.PLATE,"actual four finite plates allocated")
	bun_clear(1,&"plates")
	check(face_actual(&"plates",2) and not kitchen.state.can_use(2,&"plates") and not kitchen.try_interact(2,&"plates"),"actual fifth plate refused")
	for id in [&"bench_2",&"prep",&"prep2"]:
		bun_clear(1,id);route_use(id,2);bun_clear(1,&"plates");route_use(&"plates",2)
	bun_clear(2,&"plates");route_use(&"plates",1);check(kitchen.state.clean_plates==4,"all four actual plates returned")
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(39));active_game._select_level(39);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(39)==42 and kitchen.motion.decks.size() in [4,5],"formal display43 two bridge deck")
	await city_setup(true);city_plates()
	var schedule:=[0,1,2,0,1,2,0,1,2,0,1]
	for duo in [false,true]:
		await city_setup(duo);bun_handoffs=0;mixed=0
		var p:=1;var q:=2 if duo else 1;var types:Dictionary={};var next_prepared:=false;var next_proof:=&"proof1"
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<226 and failures==0 and kitchen.state.served<11:
			var i:=kitchen.state.served;var which:int=schedule[i]
			if kitchen.state.elapsed>(226 if which==2 else 205):break
			var proof:=&"proof1" if i%2==0 else &"proof2";var steam:=&"steam" if i%2==0 else &"steam_2"
			if not next_prepared:bun_prep(p,proof)
			else:check(next_proof==proof and kitchen.state.slots[proof].item==Item.BAO_PROOFED,"actual next rising dough")
			next_prepared=false
			city_shape(which,p,q,proof,steam)
			if duo and kitchen.state.elapsed<175 and i<10:
				next_proof=&"proof2" if i%2==0 else &"proof1"
				bun_prep(p,next_proof);next_prepared=true
			if duo:bun_clear(p,&"hatch")
			city_serve(which,q,steam);types[which]=true
		kitchen.advance_work(maxf(0,270.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=3 and types.size()==3 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"complete original 270s all three recipes and minimum, finite automatic plate conservation")
		print("CITY BUN FULL duo ",duo," served ",kitchen.state.served," clean ",kitchen.state.clean_plates," wash ",kitchen.state.plates_washed," score ",kitchen.state.score," stars ",kitchen.state.stars()," handoffs ",bun_handoffs," mixed ",mixed)
	active_game.queue_free();await process_frame;print("CITY BUN PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
