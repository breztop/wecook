extends "res://tests/world27_cove_pipeline.gd"
const DISHES:=[Item.BURGER_DISH,Item.CHEESEBURGER_DISH,Item.GREEN_BURGER_DISH,Item.GARDEN_BURGER_DISH,Item.PIZZA_DISH,Item.SALAMI_PIZZA_DISH,Item.CHICKEN_PIZZA_DISH]
const HOT_PIZZAS:=[Item.HOT_PIZZA,Item.HOT_SALAMI_PIZZA,Item.HOT_CHICKEN_PIZZA]
var cooked_types:Dictionary={}
var handoffs:=0

func feast_prep_food(id:StringName,a:int,board:StringName)->void:
	route_use(id,a);route_use(board,a,kitchen.state.rules.chop_time);route_use(board,a)

func feast_plate(a:int)->void:
	route_use(&"plates" if kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0 else &"drain",a)
	check(kitchen.state.held_item(a)==Item.PLATE,"actual finite plate")

func feast_wash(a:int)->void:
	if kitchen.state.phase!=State.Phase.RUNNING:return
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",a)
	check(kitchen.state.dirty_hands[a]==n,"actual dirty plate stack")
	route_use(&"sink",a);route_use(&"sink",a,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"actual four plates restored")

func feast_park(actor:int,wanted:Vector3)->void:
	if not kitchen.co_op:return
	# Select a nearby real connected waiting cell, never overlap the other cook.
	for at in [wanted,Vector3(-8.85,.025,4.72),Vector3(-7.67,.025,4.72),Vector3(5.31,.025,1.18),Vector3(8.85,.025,-.59)]:
		var cell:=Vector2i(roundi(at.x/.59),roundi(at.z/.59))
		if regions[1].has(cell) and at.distance_to(kitchen.cooks[3-actor].position)>.75:
			park_actor(actor,at);return
	check(false,"no clear waiting cell")

func feast_burger(which:int,p:int,q:int)->void:
	feast_prep_food(&"beef",p,&"prep")
	route_use(&"pan",p)
	if p!=q:
		feast_park(p,Vector3(-8.85,.025,4.72))
		feast_handsoff()
	feast_plate(q)
	var pan:State.Slot=kitchen.state.slots[&"pan"]
	kitchen.advance_work(maxf(0,kitchen.state.rules.cook_time-pan.timer)+.02,{})
	kitchen.refresh_world()
	check(pan.item==Item.HOT_BEEF,"real cooked beef")
	route_use(&"pan",q)
	route_use(&"bun",q)
	check(kitchen.state.held_item(q)==Item.BURGER_DISH,"canonical burger base")
	var extras:Array[StringName]=[]
	if which in [1,2]:extras.append(&"cheese")
	if which==3:extras.append(&"tomato")
	if which in [2,3]:extras.append(&"lettuce")
	for id in extras:
		route_use(&"work",q)
		if p!=q:feast_park(q,Vector3(-8.85,.025,4.72))
		feast_prep_food(id,p,&"prep_2" if id==&"cheese" else &"prep")
		route_use(&"work",p)
		if p!=q:feast_park(p,Vector3(5.31,.025,1.18));handoffs+=1
		route_use(&"work",q)
	check(kitchen.state.held_item(q)==DISHES[which],"actual complete burger "+str(which))

func feast_handsoff()->void:
	handoffs+=1

func feast_pizza(which:int,p:int,q:int)->void:
	var tray:=&"bench_8" if which%2==0 else &"bench_12"
	var oven:=&"oven" if which%2==0 else &"oven_2"
	feast_prep_food(&"dough",p,&"prep_2");route_use(tray,p)
	if p!=q:feast_park(p,Vector3(-8.85,.025,4.72));handoffs+=1
	feast_prep_food(&"tomato",q,&"prep");route_use(tray,q)
	if p!=q:feast_park(q,Vector3(5.31,.025,1.18))
	feast_prep_food(&"cheese",p,&"prep_2");route_use(tray,p)
	if which>4:
		if p!=q:feast_park(p,Vector3(-8.85,.025,4.72));handoffs+=1
		feast_prep_food(&"sausage" if which==5 else &"chicken",q,&"prep_2");route_use(tray,q)
		if p!=q:feast_park(q,Vector3(5.31,.025,1.18))
	route_use(tray,p);route_use(oven,p)
	if p!=q:feast_park(p,Vector3(-8.85,.025,4.72));handoffs+=1
	feast_plate(q)
	var slot:State.Slot=kitchen.state.slots[oven]
	kitchen.advance_work(maxf(0,kitchen.state.rules.bake_time-slot.timer)+.03,{})
	kitchen.refresh_world()
	check(slot.item==HOT_PIZZAS[which-4],"actual baked pizza "+str(which))
	route_use(oven,q)
	check(kitchen.state.held_item(q)==DISHES[which],"actual plated pizza "+str(which))

func feast_serve(which:int,p:int,q:int)->void:
	var before:=kitchen.state.served
	while kitchen.state.matching_order(DISHES[which])<0 and kitchen.state.elapsed<420 and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.25,{})
	route_use(&"hatch",q)
	check(kitchen.state.served==before+1,"actual original matching ticket delivered")
	if kitchen.state.served==before+1:cooked_types[which]=true
	if which>=4 and kitchen.state.phase==State.Phase.RUNNING:
		var tray:=&"bench_8" if which%2==0 else &"bench_12"
		var oven:=&"oven" if which%2==0 else &"oven_2"
		route_use(oven,p);route_use(tray,p)
		check(kitchen.state.slots[tray].item==Item.TRAY_0,"actual tray returned")
	if kitchen.state.awaiting_pickup>=2:feast_wash(q)
	print("FEAST MEAL ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)

func feast_meal(which:int,duo:bool)->void:
	var p:=1;var q:=2 if duo else 1
	if duo:feast_park(q,Vector3(5.31,.025,1.18))
	if which<4:feast_burger(which,p,q)
	else:feast_pizza(which,p,q)
	feast_serve(which,p,q)

func feast_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
	check(kitchen.state.rules.duration==434 and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==14 and kitchen.state.rules.recipes.size()==7,"original authored rules")
	feast_printaudit()
func feast_printaudit()->void:
	print("FEAST GRID ",regions[1].size()," stations ",kitchen.stations.size())

# Same actual pose and shared movement code; only the authored burner phase differs.
func feast_fire_regression()->void:
	kitchen.start_shift(false);kitchen.set_physics_process(false);await physics_frame
	var fire=kitchen.motion.fires[0]
	var at:Vector3=fire.position+Vector3.BACK*.75+Vector3.UP*.025
	var displacements:Array[float]=[]
	for stamp in [1.0,5.0]:
		kitchen.motion.seek(stamp)
		kitchen.cooks[1].position=at;kitchen.cooks[1].velocity=Vector3.ZERO
		await physics_frame
		kitchen.drive_actor(1,Vector2.ZERO,1.0/60.0)
		check(fire.active_fire==(stamp==5.0),"original burner active phase")
		check(not kitchen.fallen(1),"actual supported burner edge")
		displacements.append(kitchen.cooks[1].position.z-at.z)
		print("FEAST FIRE stamp=",stamp," active=",fire.active_fire," displacement=",displacements[-1]," flow=",kitchen.motion.flow(at))
	check(displacements[1]-displacements[0]>.08,"original actual active burner repels chef through drive_actor")

func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(33));active_game._select_level(33);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(33)==36,"formal display37")
	await feast_fire_regression()
	for duo in [false,true]:
		await feast_setup(duo)
		handoffs=0;cooked_types.clear()
		# Full 434s, preserving authored recipe schedule and route distances.
		for i in 7:
			if kitchen.state.elapsed>(300 if duo else 370) or kitchen.state.phase!=State.Phase.RUNNING or failures>0:break
			feast_meal(i,duo)
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0:feast_wash(2 if duo else 1)
		kitchen.advance_work(maxf(0,434.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served>=4 and kitchen.state.clean_plates+kitchen.state.awaiting_pickup+kitchen.state.in_sink==4,"full authored shift successful & finite plate conservation")
		print("FEAST FULL duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," pending ",kitchen.state.awaiting_pickup," score ",kitchen.state.score," stars ",kitchen.state.stars()," types ",cooked_types.keys()," handoffs ",handoffs)
		# Verify any remaining recipes using a new unmodified authentic shift
		# with their actual ticket release; not counted as full-shift deliveries.
		for i in 7:
			if cooked_types.has(i):continue
			await feast_setup(duo)
			kitchen.advance_work(float(i*28)+.1,{})
			feast_meal(i,duo);check(cooked_types.has(i),"remaining original recipe")
		check(cooked_types.size()==7,"all seven real authored recipes")
	active_game.queue_free();await process_frame;print("FEAST PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
