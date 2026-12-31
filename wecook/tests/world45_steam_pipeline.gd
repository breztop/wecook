extends "res://tests/world41_pork_pipeline.gd"
const MENU:=[Item.MANTOU_DISH,Item.PORK_BAO_DISH,Item.GREEN_BAO_DISH,Item.BEEF_CARROT_BAO_DISH,Item.SHRIMP_BAO_DISH,Item.SCALLION_ROLL_DISH]
const RAW:=[Item.RAW_MANTOU,Item.RAW_PORK_BAO,Item.RAW_GREEN_BAO,Item.RAW_BEEF_CARROT_BAO,Item.RAW_SHRIMP_BAO,Item.RAW_SCALLION_ROLL]
const HOT:=[Item.HOT_MANTOU,Item.HOT_PORK_BAO,Item.HOT_GREEN_BAO,Item.HOT_BEEF_CARROT_BAO,Item.HOT_SHRIMP_BAO,Item.HOT_SCALLION_ROLL]

func steam_meal(which:int,p:int,q:int,proof:StringName,steam:StringName)->void:
	bun_prep(p,proof);route_use(proof,p)
	if which!=0:
		route_use(&"roll",p,State.BAO_ROLL_TIME);route_use(&"roll",p)
	if p!=q:
		route_use(&"bench",p);bun_clear(p,&"bench");route_use(&"bench",q)
	route_use(&"form",q)
	if which!=0:
		var stocks:Array=[[],[&"pork"],[&"bok",&"mush"],[&"beef",&"carrot"],[&"shrimp"],[&"onion"]][which]
		for stock in stocks:
			route_use(stock,q);route_use(&"prep",q,kitchen.state.rules.chop_time);route_use(&"prep",q)
			if stocks.size()==2:route_use(&"mixfill",q)
		if stocks.size()==2:
			route_use(&"mixfill",q,kitchen.state.rules.mix_time);route_use(&"mixfill",q)
		route_use(&"form",q)
	route_use(&"form",q,State.BAO_FORM_TIME);route_use(&"form",q)
	check(kitchen.state.held_item(q)==RAW[which],"actual raw menu")
	route_use(steam,q);route_use(&"plates",q)
	var slot:State.Slot=kitchen.state.slots[steam]
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.02,{})
	kitchen.refresh_world()
	check(slot.item==HOT[which],"actual steamed menu")
	route_use(steam,q)
	check(kitchen.state.held_item(q)==MENU[which],"actual plated menu")
	while kitchen.state.matching_order(MENU[which])<0 and kitchen.state.elapsed<350 and kitchen.state.phase==State.Phase.RUNNING:
		kitchen.advance_work(.25,{})
	var was:=kitchen.state.served
	route_use(&"hatch",q)
	check(kitchen.state.served==was+1 and kitchen.state.clean_plates==4 and kitchen.state.plates_washed==0 and kitchen.state.awaiting_pickup==0,"actual menu delivered with auto plate returned")
	print("WORLD45 MENU ",which," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)

func _run()->void:
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(41));active_game._select_level(41);active_game._start_shift(true);kitchen=active_game.kitchen
	check(Order.stop_for_id(41)==44 and kitchen.scene_file_path=="res://levels/level_42/kitchen.tscn","formal display45")
	for duo in [false,true]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
		for id in kitchen.stations:check(not approaches[id].is_empty(),"actual reachable "+id)
		check(kitchen.state.rules.duration==360 and kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==4 and kitchen.state.rules.order_schedule.size()==15 and kitchen.state.rules.recipes.size()==6 and kitchen.state.rules.minimum_deliveries==5 and kitchen.state.rules.star_scores==Vector3i(1330,1925,2520),"original 360s difficulty")
		for i in 6:
			if failures>0:break
			steam_meal(i,1,2 if duo else 1,&"proof1" if i%2==0 else &"proof2",&"steam" if i%2==0 else &"steam_2")
		kitchen.advance_work(maxf(0,360.1-kitchen.state.elapsed),{})
		check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.served==6 and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.plates_washed==0,"complete original duration six menus and no invented wash")
		print("WORLD45 COMPLETE duo ",duo," served ",kitchen.state.served," score ",kitchen.state.score," stars ",kitchen.state.stars())
	print("WORLD45 PIPELINE ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
