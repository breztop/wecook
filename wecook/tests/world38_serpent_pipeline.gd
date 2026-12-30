extends "res://tests/world27_cove_pipeline.gd"
const SERPENT_DISHES:=[Item.CHEESEBURGER_DISH,Item.GREEN_BURGER_DISH]
const SERPENT_TRACK:=[&"bench_13",&"bench_14",&"bench_15",&"bench_16",&"bench_17",&"bench_18",&"bench_20",&"bench_26",&"bench_25",&"bench_24",&"bench_23",&"bench_22",&"bench_21"]
var handoffs:=0
var belt_meals:=0
func serpent_clear(actor:int,id:StringName)->void:
	if not kitchen.co_op:return
	var cook=kitchen.cooks[actor];var station=kitchen.stations[id]
	var candidates:Array=[]
	for cell in regions[1]:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if station.horizontal_offset(at).length()>=1.4 and at.distance_to(kitchen.cooks[3-actor].position)>.75:candidates.append(at)
	candidates.sort_custom(func(a,b):return a.distance_to(cook.position)<b.distance_to(cook.position))
	if not candidates.is_empty():park_actor(actor,candidates[0])
	else:check(false,"actual clear waiting cell")
func serpent_prep(id:StringName,a:int,board:StringName)->void:
	route_use(id,a);route_use(board,a,kitchen.state.rules.chop_time);route_use(board,a)
func serpent_wash(a:int)->void:
	if kitchen.state.phase!=State.Phase.RUNNING:return
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	if kitchen.co_op:serpent_clear(3-a,&"returns")
	if not route_use(&"returns",a):return
	check(kitchen.state.dirty_hands.get(a,0)==n,"actual dirty stack")
	if kitchen.co_op:serpent_clear(3-a,&"sink")
	route_use(&"sink",a);route_use(&"sink",a,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"actual four plates restored")
func serpent_belt_invariant()->void:
	# Explicitly isolated fixture tests the current real conveyor graph.
	check(kitchen.motion.tracks.size()==1 and kitchen.motion.tracks[0]==PackedStringArray(SERPENT_TRACK),"original thirteen-station serpent line")
	var state=kitchen.state
	for i in SERPENT_TRACK.size():
		var id=SERPENT_TRACK[i]
		check(state.slots[id].kind==State.Kind.COUNTER,"actual belt counter "+id)
		if i>0:check(absf(kitchen.stations[id].position.distance_to(kitchen.stations[SERPENT_TRACK[i-1]].position)-1.18)<.001,"actual adjacent link "+id)
	# Original authoritative tick must move only one tile and preserve receiver cargo.
	state.slots[SERPENT_TRACK[0]].item=Item.BEEF
	state.slots[SERPENT_TRACK[0]].timer=2.1
	kitchen.advance_work(1.36,{})
	check(state.slots[SERPENT_TRACK[0]].item==Item.EMPTY and state.slots[SERPENT_TRACK[1]].item==Item.BEEF and is_equal_approx(state.slots[SERPENT_TRACK[1]].timer,2.1),"single tick and processing state conserved")
	for id in SERPENT_TRACK:state.slots[id].item=Item.BEEF
	kitchen.advance_work(1.36,{})
	for id in SERPENT_TRACK:check(state.slots[id].item==Item.BEEF,"actual blocked belt retains all cargo")
	for id in SERPENT_TRACK:state.slots[id].reset()
	print("SERPENT BELT thirteen tiles, blocked entire line retained")
func serpent_meal(which:int,duo:bool)->void:
	var p:=1;var q:=2 if duo else 1
	if duo:serpent_clear(q,&"bench_13")
	route_use(&"beef",p)
	route_use(&"bench_13",p)
	check(kitchen.state.held_item(p)==Item.EMPTY,"actual beef enters original belt")
	if duo:serpent_clear(p,&"bench_13");handoffs+=1
	var assembly:=&"work" if belt_meals==0 else &"bench_3"
	var garnish_area:=&"bench_4"
	# During the original authoritative belt transit, P1 prepares real toppings
	# on ordinary shared work surfaces while P2 is ready for the terminal cargo.
	if duo:
		serpent_prep(&"cheese",p,&"prep_2");route_use(assembly,p)
		check(kitchen.state.slots[assembly].item==Item.CUT_CHEESE,"actual cheese staged while belt runs")
		serpent_clear(p,assembly);handoffs+=1
		if which==1:
			serpent_prep(&"lettuce",p,&"prep_2");route_use(garnish_area,p)
			check(kitchen.state.slots[garnish_area].item==Item.CUT_LETTUCE,"actual lettuce staged")
			serpent_clear(p,garnish_area);handoffs+=1
	while kitchen.state.slots[&"bench_21"].item!=Item.BEEF and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.15,{})
	check(kitchen.state.slots[&"bench_21"].item==Item.BEEF,"real beef traverses all twelve edges")
	route_use(&"bench_21",q)
	check(kitchen.state.held_item(q)==Item.BEEF,"real terminal cargo collected once")
	belt_meals+=1
	route_use(&"prep",q,kitchen.state.rules.chop_time);route_use(&"prep",q);route_use(&"pan",q)
	route_use(&"plates" if kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0 else &"drain",q)
	var pan:State.Slot=kitchen.state.slots[&"pan"]
	kitchen.advance_work(maxf(0,kitchen.state.rules.cook_time-pan.timer)+.02,{})
	kitchen.refresh_world()
	check(pan.item==Item.HOT_BEEF,"actual cooked beef")
	route_use(&"pan",q);route_use(&"bun",q)
	check(kitchen.state.held_item(q)==Item.BURGER_DISH,"canonical burger base")
	if duo:
		serpent_clear(p,assembly)
		route_use(assembly,q)
		if which==1:
			serpent_clear(p,garnish_area)
			route_use(garnish_area,q)
	else:
		var extras:Array[StringName]=[&"cheese"]
		if which==1:extras.append(&"lettuce")
		for id in extras:
			route_use(assembly,q)
			serpent_prep(id,p,&"prep_2")
			route_use(assembly,p)
			route_use(assembly,q)
	check(kitchen.state.held_item(q)==SERPENT_DISHES[which],"actual canonical original burger "+str(which))
	var before:=kitchen.state.served
	while kitchen.state.matching_order(SERPENT_DISHES[which])<0 and kitchen.state.elapsed<375 and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.25,{})
	if duo:serpent_clear(p,&"hatch")
	route_use(&"hatch",q)
	check(kitchen.state.served==before+1,"actual original order served")
	if kitchen.state.awaiting_pickup>=2:serpent_wash(q)
	print("SERPENT MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
func serpent_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==394 and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==16 and kitchen.state.rules.recipes.size()==2,"original authored difficulty")
	print("SERPENT GRID ",regions[1].size()," station ",kitchen.stations.size())
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(34));active_game._select_level(34);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(34)==37 and kitchen.motion.support(Vector3.ZERO)==null,"formal display38 original open water")
	await serpent_setup(true);serpent_belt_invariant()
	for duo in [false,true]:
		await serpent_setup(duo);handoffs=0;belt_meals=0
		var recipes:Dictionary={}
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<315 and failures==0:
			var i:=kitchen.state.served%2
			serpent_meal(i,duo)
			recipes[i]=true
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0:serpent_wash(2 if duo else 1)
		kitchen.advance_work(maxf(0,394.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=5 and kitchen.state.clean_plates+kitchen.state.awaiting_pickup+kitchen.state.in_sink==4 and recipes.size()==2,"complete original 394s shift, both recipes, minimum and conserved plates")
		print("SERPENT FULL duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," pending ",kitchen.state.awaiting_pickup," score ",kitchen.state.score," stars ",kitchen.state.stars()," belt meals ",belt_meals," handoffs ",handoffs)
	active_game.queue_free();await process_frame;print("SERPENT PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
