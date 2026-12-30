extends "res://tests/world41_pork_pipeline.gd"
const GREEN_DISHES:=[Item.PORK_BAO_DISH,Item.GREEN_BAO_DISH]
var mix_pairs:=0
func filling(which:int,a:int)->void:
	if which==0:
		route_use(&"pork",a);route_use(&"prep",a,kitchen.state.rules.chop_time);route_use(&"prep",a)
		check(kitchen.state.held_item(a)==Item.CUT_PORK,"actual chopped pork");return
	for id in [&"bok",&"mush"]:
		route_use(id,a);route_use(&"prep2",a,kitchen.state.rules.chop_time);route_use(&"prep2",a)
		check(kitchen.state.held_item(a)==(Item.CUT_BOK_CHOY if id==&"bok" else Item.CUT_MUSHROOM),"actual chopped green filling")
		if id==&"mush":
			check(kitchen.state.action_hint(a,&"mixfill")=="Add matching filling","actual matching hint")
		route_use(&"mixfill",a)
	check(kitchen.state.slots[&"mixfill"].item==Item.GREEN_FILL_UNMIXED and kitchen.state.touch_action_label(a,&"mixfill")=="Mix","actual two chopped ingredients and work verb")
	route_use(&"mixfill",a,kitchen.state.rules.mix_time);route_use(&"mixfill",a)
	check(kitchen.state.held_item(a)==Item.GREEN_FILL,"actual finished green filling")
	mix_pairs+=1
func prepare_green(which:int,p:int,q:int,proof:StringName,steam:StringName)->void:
	route_use(proof,p);route_use(&"roll",p,State.BAO_ROLL_TIME);route_use(&"roll",p)
	check(kitchen.state.held_item(p)==Item.BAO_WRAPPER,"actual rolled wrapper")
	if p!=q:
		route_use(&"bench",p)
		check(kitchen.state.slots[&"bench"].item==Item.BAO_WRAPPER,"actual wrapper handoff")
		bun_clear(p,&"bench");route_use(&"bench",q);bun_handoffs+=1
	route_use(&"form",q)
	filling(which,q)
	route_use(&"form",q);route_use(&"form",q,State.BAO_FORM_TIME);route_use(&"form",q)
	var raw:=Item.RAW_PORK_BAO if which==0 else Item.RAW_GREEN_BAO
	check(kitchen.state.held_item(q)==raw,"actual shaped bun")
	route_use(steam,q);check(kitchen.state.slots[steam].item==raw,"actual raw bun loaded")
func serve_green(which:int,a:int,steam:StringName)->void:
	route_use(&"plates",a);check(kitchen.state.held_item(a)==Item.PLATE and kitchen.state.clean_plates==3,"actual finite plate")
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==(Item.HOT_PORK_BAO if which==0 else Item.HOT_GREEN_BAO),"actual steamed recipe")
	route_use(steam,a);check(kitchen.state.held_item(a)==GREEN_DISHES[which],"actual plated recipe")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(GREEN_DISHES[which])<0 and kitchen.state.elapsed<238 and kitchen.state.phase==State.Phase.RUNNING:kitchen.advance_work(.25,{})
	route_use(&"hatch",a)
	check(kitchen.state.served==before+1 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"actual service and automatic finite plate return")
	print("GREEN BUN MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
func setup_green(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==240 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==9 and kitchen.state.rules.recipes.size()==2 and kitchen.state.rules.minimum_deliveries==3 and kitchen.state.rules.star_scores==Vector3i(775,1120,1470),"original authored difficulty")
	print("GREEN BUN GRID ",regions[1].size()," stations ",kitchen.stations.size()," mixfill ",kitchen.stations[&"mixfill"].position)
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(38));active_game._select_level(38);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(38)==41 and kitchen.motion.decks.size()==3,"formal display42 original U deck")
	await setup_green(true);bun_plate_limit()
	var schedule:=[0,1,0,1,0,1,0,1,1]
	for duo in [false,true]:
		await setup_green(duo);bun_handoffs=0;mix_pairs=0
		var p:=1;var q:=2 if duo else 1
		var next_prepared:=false;var next_proof:=&"proof1";var types:Dictionary={}
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<188 and failures==0 and kitchen.state.served<9:
			var i:=kitchen.state.served;var which:int=schedule[i]
			if kitchen.state.elapsed>(196 if which==0 else 188):break
			var proof:=&"proof1" if i%2==0 else &"proof2";var steam:=&"steam" if i%2==0 else &"steam_2"
			if not next_prepared:bun_prep(p,proof)
			else:check(next_proof==proof and kitchen.state.slots[proof].item==Item.BAO_PROOFED,"actual next proof ready")
			next_prepared=false
			prepare_green(which,p,q,proof,steam)
			if duo and kitchen.state.elapsed<155 and i<8:
				next_proof=&"proof2" if i%2==0 else &"proof1"
				bun_prep(p,next_proof);next_prepared=true
			if duo:bun_clear(p,&"hatch")
			serve_green(which,q,steam);types[which]=true
		kitchen.advance_work(maxf(0,240.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=3 and types.size()==2 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"complete original 240s both recipes and minimum, finite automatic plate conservation")
		print("GREEN BUN FULL duo ",duo," served ",kitchen.state.served," clean ",kitchen.state.clean_plates," wash ",kitchen.state.plates_washed," score ",kitchen.state.score," stars ",kitchen.state.stars()," handoffs ",bun_handoffs," mixed ",mix_pairs)
	active_game.queue_free();await process_frame;print("GREEN BUN PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
