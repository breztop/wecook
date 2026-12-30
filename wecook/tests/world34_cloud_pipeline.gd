extends "res://tests/world27_cove_pipeline.gd"
const RAW_CAKES:=[Item.RAW_HONEY_CAKE,Item.RAW_COCOA_CAKE,Item.RAW_CARROT_CAKE]
const HOT_CAKES:=[Item.HOT_HONEY_CAKE,Item.HOT_COCOA_CAKE,Item.HOT_CARROT_CAKE]
const CAKES:=[Item.HONEY_CAKE_DISH,Item.COCOA_CAKE_DISH,Item.CARROT_CAKE_DISH]
var transfers:=0
func cake_prep(id:StringName,a:int)->void:
	route_use(id,a);route_use(&"prep",a,kitchen.state.rules.chop_time);route_use(&"prep",a)
func cake_wash(a:int)->void:
	if kitchen.state.phase!=State.Phase.RUNNING:return
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",a);check(kitchen.state.dirty_hands.get(a,0)==n,"actual dirty stack")
	route_use(&"sink",a);route_use(&"sink",a,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"four clean plates after washing")
func cake_meal(index:int,a:int,duo:bool)->void:
	if duo:park_actor(3-a,Vector3(2.36 if a==1 else -2.36,.025,-4.13))
	route_use(&"flour",a);route_use(&"mixer",a)
	cake_prep(&"honey",a);route_use(&"mixer",a)
	if index>0:
		cake_prep(&"chocolate" if index==1 else &"carrot",a);route_use(&"mixer",a)
	route_use(&"egg",a);route_use(&"mixer",a)
	kitchen.advance_work(kitchen.state.rules.mix_time+.02,{});kitchen.refresh_world()
	route_use(&"mixer",a);check(kitchen.state.held_item(a)==RAW_CAKES[index],"actual complete cake batter")
	route_use(&"bench_6",a);kitchen.advance_work(1.35+.02,{});kitchen.refresh_world()
	check(kitchen.state.slots[&"bench_10"].item==RAW_CAKES[index] and kitchen.state.slots[&"bench_6"].item==Item.EMPTY,"real belt carries one batter")
	transfers+=1
	if duo:
		park_actor(a,Vector3(-1.18,.025,-4.13) if a==1 else Vector3(2.36,.025,-4.13));a=3-a
	route_use(&"bench_10",a);route_use(&"oven",a)
	check(kitchen.state.held_item(a)==Item.BOWL,"shared reusable bowl retained")
	route_use(&"mixer",a)
	var rack:=&"plates" if kitchen.state.slots[&"plates"].stack>0 else &"drain"
	route_use(rack,a)
	var oven:State.Slot=kitchen.state.slots[&"oven"];kitchen.advance_work(maxf(0,kitchen.state.rules.bake_time-oven.timer)+.02,{})
	check(oven.item==HOT_CAKES[index],"actual baked cake")
	route_use(&"oven",a);check(kitchen.state.held_item(a)==CAKES[index],"actual plated cake")
	var before:=kitchen.state.served
	while kitchen.state.matching_order(CAKES[index])<0 and kitchen.state.elapsed<375:kitchen.advance_work(.25,{})
	route_use(&"hatch" if a==1 else &"hatch_2",a);check(kitchen.state.served==before+1,"actual service")
	if kitchen.state.awaiting_pickup>=2:cake_wash(a)
	print("CLOUD MEAL ",index," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)
func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(30));active_game._select_level(30);active_game._start_shift(true);kitchen=active_game.kitchen
	for duo in [false,true]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame;transfers=0
		regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
		for id in kitchen.stations:check(not approaches[id].is_empty(),"real target "+id)
		print("CLOUD GRID ",regions[1].size()," stations ",kitchen.stations.size())
		var types:Dictionary={}
		while kitchen.state.phase==State.Phase.RUNNING and kitchen.state.elapsed<345 and failures==0:
			var i:=-1
			for ticket in kitchen.state.orders:
				if ticket.expires_at-kitchen.state.elapsed>42:i=kitchen.state.rules.recipes.find(ticket.recipe);break
			if i<0:kitchen.advance_work(.5,{});continue
			var a:=2 if duo and kitchen.state.served%2 else 1
			await cake_meal(i,a,duo);types[i]=true
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0:cake_wash(1)
		kitchen.advance_work(maxf(0,390.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=4 and kitchen.state.clean_plates+kitchen.state.awaiting_pickup+kitchen.state.in_sink==4 and types.size()==3,"full original shift & plate conservation")
		print("CLOUD FULL duo ",duo," served ",kitchen.state.served," wash ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," pending ",kitchen.state.awaiting_pickup," score ",kitchen.state.score," stars ",kitchen.state.stars()," belt transfers ",transfers)
	active_game.queue_free();await process_frame;print("CLOUD PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
