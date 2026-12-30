extends "res://tests/world27_cove_pipeline.gd"
var mantou_handoffs:=0
func mantou_prep(a:int,proof:StringName)->void:
	route_use(&"flour",a);route_use(&"mix",a,kitchen.state.rules.mix_time);route_use(&"mix",a)
	check(kitchen.state.held_item(a)==Item.BAO_KNEADED,"actual kneaded flour")
	route_use(proof,a)
	var slot:State.Slot=kitchen.state.slots[proof]
	kitchen.advance_work(maxf(0,State.BAO_PROOF_TIME-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==Item.BAO_PROOFED,"actual automatic proof")
func mantou_shape(a:int,id:StringName,steam:StringName)->void:
	route_use(id,a);route_use(&"form",a,State.BAO_FORM_TIME);route_use(&"form",a)
	check(kitchen.state.held_item(a)==Item.RAW_MANTOU,"actual formed mantou")
	route_use(steam,a)
	check(kitchen.state.slots[steam].item==Item.RAW_MANTOU,"actual raw mantou loaded")
func mantou_serve(a:int,steam:StringName)->void:
	route_use(&"plates",a)
	check(kitchen.state.held_item(a)==Item.PLATE,"actual auto plate takes without finite stock")
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==Item.HOT_MANTOU,"actual steamed mantou")
	route_use(steam,a)
	check(kitchen.state.held_item(a)==Item.MANTOU_DISH,"actual canonical plated mantou")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(Item.MANTOU_DISH)<0 and kitchen.state.elapsed<178 and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.25,{})
	route_use(&"hatch",a)
	check(kitchen.state.served==before+1 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"actual served auto plate returns with no fabricated washing")
	print("MANTOU MEAL served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," auto plates ",kitchen.state.clean_plates)
func mantou_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==180 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==0 and kitchen.state.rules.order_schedule.size()==7 and kitchen.state.rules.minimum_deliveries==3,"original authored rules")
	print("MANTOU GRID ",regions[1].size()," stations ",kitchen.stations.size())
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(36));active_game._select_level(36);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(36)==39,"formal display40")
	for duo in [false,true]:
		await mantou_setup(duo);mantou_handoffs=0
		var p:=1;var q:=2 if duo else 1
		var next_prepared:=false
		var next_proof:=&"proof1"
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<144 and failures==0:
			var i:=kitchen.state.served
			var proof:=&"proof1" if i%2==0 else &"proof2"
			var steam:=&"steam" if i%2==0 else &"steam_2"
			if not next_prepared:mantou_prep(p,proof)
			else:check(next_proof==proof and kitchen.state.slots[proof].item==Item.BAO_PROOFED,"real next dough ready")
			next_prepared=false
			if duo:
				route_use(proof,p);route_use(&"bench_3",p)
				check(kitchen.state.slots[&"bench_3"].item==Item.BAO_PROOFED,"actual shared countertop dough handoff")
				park_actor(p,Vector3(-5.31,.025,0));mantou_handoffs+=1
				mantou_shape(q,&"bench_3",steam)
				# The second real proofing rack is used while the existing steamer cooks; no fabricated overlap or score.
				if kitchen.state.elapsed<120 and i<6:
					next_proof=&"proof2" if i%2==0 else &"proof1"
					mantou_prep(p,next_proof)
					next_prepared=true
			else:mantou_shape(q,proof,steam)
			mantou_serve(q,steam)
			if duo and kitchen.state.phase==State.Phase.RUNNING:park_actor(q,Vector3(5.31,.025,0))
		kitchen.advance_work(maxf(0,180.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=3 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"full 180s original minimum and automatic plates")
		print("MANTOU FULL duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," pending ",kitchen.state.awaiting_pickup," score ",kitchen.state.score," stars ",kitchen.state.stars()," handoffs ",mantou_handoffs)
	active_game.queue_free();await process_frame;print("MANTOU PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
