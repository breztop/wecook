extends "res://tests/world40_mantou_hint.gd"
const BUN_DISHES:=[Item.MANTOU_DISH,Item.PORK_BAO_DISH]
var bun_handoffs:=0
func bun_clear(a:int,id:StringName)->void:
	if not kitchen.co_op:return
	var cook=kitchen.cooks[a];var station=kitchen.stations[id]
	var candidates:Array=[]
	for cell in regions[1]:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if station.horizontal_offset(at).length()>=1.4 and at.distance_to(kitchen.cooks[3-a].position)>.75:candidates.append(at)
	candidates.sort_custom(func(x,y):return x.distance_to(cook.position)<y.distance_to(cook.position))
	if not candidates.is_empty():park_actor(a,candidates[0])
	else:check(false,"actual clear waiting cell")

func bun_prep(a:int,proof:StringName)->void:
	route_use(&"flour",a);route_use(&"mix",a,kitchen.state.rules.mix_time);route_use(&"mix",a)
	check(kitchen.state.held_item(a)==Item.BAO_KNEADED,"actual kneaded flour")
	route_use(proof,a)
	var slot:State.Slot=kitchen.state.slots[proof]
	kitchen.advance_work(maxf(0,State.BAO_PROOF_TIME-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==Item.BAO_PROOFED,"actual automatic proof")

func bun_shape(which:int,p:int,q:int,proof:StringName,steam:StringName)->void:
	route_use(proof,p)
	if which==1:
		route_use(&"roll",p,State.BAO_ROLL_TIME);route_use(&"roll",p)
		check(kitchen.state.held_item(p)==Item.BAO_WRAPPER,"actual rolled wrapper")
	if p!=q:
		route_use(&"bench",p)
		check(kitchen.state.slots[&"bench"].item==(Item.BAO_WRAPPER if which==1 else Item.BAO_PROOFED),"actual ordinary shared dough countertop")
		bun_clear(p,&"bench");bun_handoffs+=1
		route_use(&"bench",q)
	route_use(&"form",q)
	if which==1:
		route_use(&"pork",q);route_use(&"prep",q,kitchen.state.rules.chop_time);route_use(&"prep",q)
		check(kitchen.state.held_item(q)==Item.CUT_PORK,"actual chopped raw pork")
		route_use(&"form",q)
	route_use(&"form",q,State.BAO_FORM_TIME);route_use(&"form",q)
	check(kitchen.state.held_item(q)==(Item.RAW_PORK_BAO if which==1 else Item.RAW_MANTOU),"actual formed recipe")
	route_use(steam,q)
	check(kitchen.state.slots[steam].item==(Item.RAW_PORK_BAO if which==1 else Item.RAW_MANTOU),"actual bun loaded")

func bun_serve(which:int,a:int,steam:StringName)->void:
	route_use(&"plates",a)
	check(kitchen.state.held_item(a)==Item.PLATE and kitchen.state.clean_plates==3,"actual one finite plate drawn from four automatic")
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==(Item.HOT_PORK_BAO if which==1 else Item.HOT_MANTOU),"actual steamed bun")
	route_use(steam,a)
	check(kitchen.state.held_item(a)==BUN_DISHES[which],"actual canonical plated bun")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(BUN_DISHES[which])<0 and kitchen.state.elapsed<208 and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.25,{})
	route_use(&"hatch",a)
	check(kitchen.state.served==before+1 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"actual serving returns finite auto plate; no washing invented")
	print("PORK BUN MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," plates ",kitchen.state.clean_plates)

func bun_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==210 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==8 and kitchen.state.rules.recipes.size()==2 and kitchen.state.rules.minimum_deliveries==3,"original authored difficulty")
	print("PORK BUN GRID ",regions[1].size()," stations ",kitchen.stations.size())

func bun_plate_limit()->void:
	# Isolated inventory check using ordinary real crate, rack and counters.
	for id in [&"bench",&"bench_2",&"bench_3"]:
		route_use(&"plates",1);route_use(id,1)
		check(kitchen.state.slots[id].item==Item.PLATE,"actual staged finite plate")
	route_use(&"plates",1)
	check(kitchen.state.clean_plates==0 and kitchen.state.held_item(1)==Item.PLATE,"four actual plates are simultaneously allocated")
	bun_clear(1,&"plates")
	check(face_actual(&"plates",2) and not kitchen.state.can_use(2,&"plates"),"actual fifth plate cannot be obtained")
	check(not kitchen.try_interact(2,&"plates") and kitchen.state.held_item(2)==Item.EMPTY,"actual empty rack rejects extra plate")
	for id in [&"bench",&"bench_2",&"bench_3"]:
		bun_clear(1,id);route_use(id,2);bun_clear(1,&"plates");route_use(&"plates",2)
	bun_clear(2,&"plates");route_use(&"plates",1)
	check(kitchen.state.clean_plates==4 and kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.held_item(2)==Item.EMPTY,"all actual four plates recovered")

func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(37));active_game._select_level(37);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(37)==40 and kitchen.motion.decks.size()==2,"formal display41 original L deck")
	await bun_setup(true);bun_plate_limit()
	var schedule:=[0,1,0,1,0,1,1,0]
	for duo in [false,true]:
		await bun_setup(duo);bun_handoffs=0
		var p:=1;var q:=2 if duo else 1
		var next_prepared:=false;var next_proof:=&"proof1"
		var types:Dictionary={}
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<169 and failures==0 and kitchen.state.served<8:
			var i:=kitchen.state.served
			var which:int=schedule[i]
			if kitchen.state.elapsed>(174 if which==0 else 166):break
			var proof:=&"proof1" if i%2==0 else &"proof2"
			var steam:=&"steam" if i%2==0 else &"steam_2"
			if not next_prepared:bun_prep(p,proof)
			else:check(next_proof==proof and kitchen.state.slots[proof].item==Item.BAO_PROOFED,"actual next proof ready")
			next_prepared=false
			bun_shape(which,p,q,proof,steam)
			if duo and kitchen.state.elapsed<145 and i<7:
				next_proof=&"proof2" if i%2==0 else &"proof1"
				bun_prep(p,next_proof);next_prepared=true
			if duo:bun_clear(p,&"hatch")
			bun_serve(which,q,steam);types[which]=true
		kitchen.advance_work(maxf(0,210.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=3 and types.size()==2 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.in_sink==0 and kitchen.state.plates_washed==0,"complete original 210s both recipes and minimum, finite auto plate conservation")
		print("PORK BUN FULL duo ",duo," served ",kitchen.state.served," clean ",kitchen.state.clean_plates," wash ",kitchen.state.plates_washed," score ",kitchen.state.score," stars ",kitchen.state.stars()," handoffs ",bun_handoffs)
	active_game.queue_free();await process_frame;print("PORK BUN PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
