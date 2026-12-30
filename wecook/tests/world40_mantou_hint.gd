extends "res://tests/world27_cove_pipeline.gd"
func visible_label(node:Node,txt:String)->bool:
	if node is Label and node.is_visible_in_tree() and (node.text.contains(txt) or String(TranslationServer.translate(node.text)).contains(txt)):return true
	for child in node.get_children():
		if visible_label(child,txt):return true
	return false

func face_actual(id:StringName,actor:int)->bool:
	var cook=kitchen.cooks[actor];var st=kitchen.stations[id]
	for cell in regions[1]:
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if st.horizontal_offset(at).length()>kitchen.REACH or at.distance_to(kitchen.cooks[3-actor].position)<.65:continue
		cook.position=at;cook.face((st.position-at).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[actor]=id
			kitchen.refresh_world();active_game._refresh_hud();return true
	return false

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(36));active_game._select_level(36);active_game._start_shift(true);kitchen=active_game.kitchen
	kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(36)==39 and kitchen.state.rules.duration==180 and kitchen.state.rules.auto_plates and kitchen.state.rules.order_schedule.size()==7 and kitchen.state.rules.recipes.size()==1 and kitchen.state.rules.minimum_deliveries==3,"original display40 rules")
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	route_use(&"flour",1);route_use(&"mix",1,kitchen.state.rules.mix_time);route_use(&"mix",1)
	check(kitchen.state.held_item(1)==Item.BAO_KNEADED,"actual kneaded dough")
	route_use(&"proof1",1);kitchen.advance_work(State.BAO_PROOF_TIME+.02,{});kitchen.refresh_world()
	check(kitchen.state.slots[&"proof1"].item==Item.BAO_PROOFED,"actual proofed dough")
	park_actor(1,Vector3(-5.31,.025,0))
	route_use(&"flour",2);check(kitchen.state.held_item(2)==Item.FLOUR,"actual second chef holds flour")
	check(face_actual(&"proof1",2),"actual focus on ready rack")
	check(kitchen.state.resolve_hand(2,&"proof1")==State.HandAction.REJECT and not kitchen.state.can_use(2,&"proof1"),"actual canonical reject")
	kitchen.set_view(0);kitchen.set_zoom(3);kitchen.camera.position=kitchen._overview
	active_game._refresh_hud()
	var wrong_hint:=kitchen.state.action_hint(2,&"proof1")
	print("MANTOU HINT ready rack held flour action=",kitchen.state.resolve_hand(2,&"proof1")," hint=",wrong_hint," visible correction=",visible_label(active_game.hud,"先放下手中的物品"))
	check(wrong_hint=="Set down your held item first","occupied ready rack rejects held flour truthfully")
	check(visible_label(active_game.hud,"先放下手中的物品"),"actual Chinese HUD occupied-rack advice")
	await snap("occupied_ready_rack")
	check(not kitchen.try_interact(2,&"proof1") and kitchen.state.held_item(2)==Item.FLOUR and kitchen.state.slots[&"proof1"].item==Item.BAO_PROOFED,"actual refused interaction changes nothing")
	check(face_actual(&"proof2",2),"actual focus on empty rack")
	check(kitchen.state.resolve_hand(2,&"proof2")==State.HandAction.REJECT,"actual wrong ingredient reject")
	var empty_hint:=kitchen.state.action_hint(2,&"proof2")
	print("MANTOU HINT empty rack held flour action=",kitchen.state.resolve_hand(2,&"proof2")," hint=",empty_hint)
	check(empty_hint=="Bring the right ingredient","empty rack rejects raw flour truthfully")
	check(not kitchen.try_interact(2,&"proof2") and kitchen.state.held_item(2)==Item.FLOUR and kitchen.state.slots[&"proof2"].item==Item.EMPTY,"empty-rack refusal remains unchanged")
	route_use(&"bench_3",2);check(kitchen.state.held_item(2)==Item.EMPTY,"actual flour staged")
	check(face_actual(&"proof1",2) and kitchen.state.can_use(2,&"proof1"),"actual empty-hand valid pickup")
	check(kitchen.state.action_hint(2,&"proof1")=="Ready to pick up","valid original pickup prompt unchanged")
	check(kitchen.try_interact(2,&"proof1") and kitchen.state.held_item(2)==Item.BAO_PROOFED,"real dough pickup unchanged")
	print("MANTOU HINT COMPLETE ",checks," checks ",failures," failures")
	active_game.queue_free();await process_frame;quit(int(failures>0))
